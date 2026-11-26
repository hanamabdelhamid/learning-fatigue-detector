import os
import numpy as np
import pandas as pd
from sklearn.model_selection import GroupShuffleSplit
from sklearn.tree import DecisionTreeClassifier
from sklearn.metrics import (precision_score, recall_score, f1_score, roc_auc_score,
                             accuracy_score, confusion_matrix)

SOURCE = "csv"          
                        
OUT_DIR = "ml_outputs/"  

# SQL Server settings (used when SOURCE == "sql")
SQL_CONN = ("DRIVER={ODBC Driver 17 for SQL Server};SERVER=localhost\\SQLEXPRESS;"
            "DATABASE=EduFatigueDW;Trusted_Connection=yes;")
# CSV path (used when SOURCE == "csv")
CSV_PATH = "algebra_2005_2006.csv"

os.makedirs(OUT_DIR, exist_ok=True)
FEATURES = ["PrevCorrect", "PrevHints", "PrevIncorrects", "PrevStepDurationSec", "AccLast10", "AccSoFar",
            "StudentKCAccSoFar", "StepInSession", "ProblemView", "OpportunityCount", "KCFailRate"]



def load_from_sql():
    import pyodbc
    q = """
    SELECT m.RowID, s.StudentID, m.PrevCorrect, m.PrevHints, m.PrevIncorrects, m.PrevStepDurationSec,
           m.AccLast10, m.AccSoFar, m.StudentKCAccSoFar, m.StepInSession, m.ProblemView,
           m.OpportunityCount, m.KCKey, m.CorrectFirstAttempt AS Target
    FROM dbo.vw_ml_dataset m
    JOIN dbo.Fact_StepAttempt f ON f.RowID = m.RowID
    JOIN dbo.Dim_Student s      ON s.StudentKey = f.StudentKey
    """
    with pyodbc.connect(SQL_CONN) as conn:
        d = pd.read_sql(q, conn)
    for c in FEATURES[:-1] + ["Target"]:
        d[c] = pd.to_numeric(d[c], errors="coerce")
    return d


def load_from_csv():
    cols = ["Row", "Anon Student Id", "Problem View", "First Transaction Time", "Step Duration (sec)",
            "Correct First Attempt", "Incorrects", "Hints", "KC(Default)", "Opportunity(Default)"]
    d = pd.read_csv(CSV_PATH, usecols=cols, dtype={"Anon Student Id": str})
    d = d.rename(columns={"Row": "RowID", "Anon Student Id": "StudentID", "Problem View": "ProblemView",
                          "First Transaction Time": "FTT", "Step Duration (sec)": "Dur",
                          "Correct First Attempt": "Target", "KC(Default)": "KC",
                          "Opportunity(Default)": "Opp"})
    d["FTT"] = pd.to_datetime(d["FTT"])
    d = d.sort_values(["StudentID", "FTT", "RowID"]).reset_index(drop=True)
    d["KCKey"] = d["KC"].fillna("Unknown KC").replace("", "Unknown KC").str.split("~~").str[0]   # first KC
    d["OpportunityCount"] = pd.to_numeric(d["Opp"].astype(str).str.split("~~").str[0], errors="coerce")
    g = d.groupby("StudentID", sort=False)
    gap = g["FTT"].diff()
    d["NewSession"] = (gap.isna() | (gap > pd.Timedelta(minutes=30))).astype(int)
    d["SessionNo"] = d.groupby("StudentID")["NewSession"].cumsum()
    d["StepInSession"] = d.groupby(["StudentID", "SessionNo"]).cumcount() + 1
    d["PrevCorrect"] = g["Target"].shift(1)
    d["PrevHints"] = g["Hints"].shift(1)
    d["PrevIncorrects"] = g["Incorrects"].shift(1)
    d["PrevStepDurationSec"] = g["Dur"].shift(1)
    d["_prev"] = g["Target"].shift(1)
    d["AccLast10"] = d.groupby("StudentID")["_prev"].rolling(10, min_periods=1).mean().reset_index(level=0, drop=True)
    d["AccSoFar"] = d.groupby("StudentID")["_prev"].expanding().mean().reset_index(level=0, drop=True)
    d["_prev_kc"] = d.groupby(["StudentID", "KCKey"])["Target"].shift(1)
    d["StudentKCAccSoFar"] = (d.groupby(["StudentID", "KCKey"])["_prev_kc"].expanding().mean()
                              .reset_index(level=[0, 1], drop=True))
    return d


df = load_from_sql() if SOURCE == "sql" else load_from_csv()
print("rows:", len(df), "| students:", df["StudentID"].nunique(), "| share correct:", round(df["Target"].mean(), 4))
print("rows with empty PrevCorrect (expected 575, one per student):", int(df["PrevCorrect"].isna().sum()))



splitter = GroupShuffleSplit(n_splits=1, test_size=0.2, random_state=42)
train_idx, test_idx = next(splitter.split(df, groups=df["StudentID"]))
train, test = df.iloc[train_idx].copy(), df.iloc[test_idx].copy()
print("train:", len(train), "rows /", train["StudentID"].nunique(), "students")
print("test: ", len(test), "rows /", test["StudentID"].nunique(), "students")



kc_fail = 1 - train.groupby("KCKey")["Target"].mean()
overall_fail = 1 - train["Target"].mean()
for d in (train, test):
    d["KCFailRate"] = d["KCKey"].map(kc_fail).fillna(overall_fail)



model = DecisionTreeClassifier(max_depth=5, class_weight="balanced", random_state=42)
model.fit(train[FEATURES], train["Target"])
y = test["Target"]
pred = model.predict(test[FEATURES])
p1 = model.predict_proba(test[FEATURES])[:, 1]      # probability of "correct on first attempt"



baseline = (y == 1).mean()
metrics = pd.DataFrame([
    ("Precision (not correct, class 0)", precision_score(y, pred, pos_label=0)),
    ("Recall (not correct, class 0)", recall_score(y, pred, pos_label=0)),
    ("F1 (not correct, class 0)", f1_score(y, pred, pos_label=0)),
    ("AUC", roc_auc_score(y, p1)),
    ("Accuracy (model)", accuracy_score(y, pred)),
    ("Baseline accuracy (always predict correct)", baseline),
], columns=["Metric", "Value"]).round(4)
print(metrics.to_string(index=False))

cm = confusion_matrix(y, pred, labels=[0, 1])
print("\nConfusion matrix (rows = actual 0/1, columns = predicted 0/1):\n", cm)

importance = (pd.DataFrame({"Feature": FEATURES, "Importance": model.feature_importances_})
              .sort_values("Importance", ascending=False).round(4))
print("\nFeature importance:\n", importance.to_string(index=False))



pr = pd.DataFrame({"RowID": test["RowID"].values, "StudentID": test["StudentID"].values,
                   "ActualCorrect": y.values, "PredictedCorrect": pred, "ProbFail": np.round(1 - p1, 4)})
pr["PredictedOutcome"] = np.where(pr.PredictedCorrect == 1, "Predicted correct", "Predicted not correct")
pr["ActualOutcome"] = np.where(pr.ActualCorrect == 1, "Correct first attempt", "Not correct first attempt")
pr["IsCorrectPrediction"] = (pr.ActualCorrect == pr.PredictedCorrect).astype(int)
pr.to_csv(OUT_DIR + "ML_Predictions.csv", index=False)

metrics.to_csv(OUT_DIR + "ML_Metrics.csv", index=False)

cm_rows = [(a, p, int(cm[i, j]))
           for i, a in enumerate(["Not correct first attempt", "Correct first attempt"])
           for j, p in enumerate(["Predicted not correct", "Predicted correct"])]
pd.DataFrame(cm_rows, columns=["Actual", "Predicted", "Steps"]).to_csv(OUT_DIR + "ML_ConfusionMatrix.csv", index=False)

importance.to_csv(OUT_DIR + "ML_FeatureImportance.csv", index=False)

st = pr.groupby("StudentID").agg(TestSteps=("RowID", "count"),
                                 ActualNotCorrectRate=("ActualCorrect", lambda s: 1 - s.mean()),
                                 AvgPredictedFailProb=("ProbFail", "mean"),
                                 FlaggedSteps=("PredictedCorrect", lambda s: int((s == 0).sum()))).reset_index()
st["FlaggedPct"] = st["FlaggedSteps"] / st["TestSteps"]
st.round(4).to_csv(OUT_DIR + "ML_StudentRisk.csv", index=False)
print("files written to", OUT_DIR)



