import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns

# --------------------------------------------------
# 1. Load the dataset
# --------------------------------------------------

file_path = "Medical Insurance Claim Analysis.csv"

df = pd.read_csv(file_path)

print("Dataset shape:", df.shape)
print("\nColumn names:")
print(df.columns.tolist())

print("\nFirst five rows:")
print(df.head())

print("\nDataset information:")
df.info()

# --------------------------------------------------
# 2. Remove extra spaces from text columns
# --------------------------------------------------

text_columns = df.select_dtypes(include="object").columns

for column in text_columns:
    df[column] = df[column].str.strip()

# --------------------------------------------------
# 3. Standardize categories
# --------------------------------------------------

df["gender"] = (
    df["gender"]
    .str.lower()
    .replace({
        "f": "Female",
        "female": "Female",
        "m": "Male",
        "male": "Male"
    })
)

df["marital_status"] = (
    df["marital_status"]
    .str.lower()
    .str.title()
)

lowercase_columns = [
    "tobacco_usage",
    "physical_activity_level",
    "diet_type",
    "policy_type",
    "hospital_tier",
    "room_category",
    "cashless_claim",
    "agent_channel"
]

for column in lowercase_columns:
    df[column] = df[column].str.lower()

# --------------------------------------------------
# 4. Clean annual income
# --------------------------------------------------

def clean_income(value):
    if pd.isna(value):
        return np.nan

    value = str(value).strip().lower()
    value = value.replace("₹", "").replace(",", "")

    if "lpa" in value:
        number = value.replace("lpa", "").strip()
        return float(number) * 100000

    try:
        return float(value)
    except ValueError:
        return np.nan


df["annual_income_inr"] = df["annual_income_inr"].apply(
    clean_income
)

# --------------------------------------------------
# 5. Convert monetary columns to numeric
# --------------------------------------------------

money_columns = [
    "sum_insured",
    "hospital_bill_amount",
    "pre_hospitalization_expense",
    "post_hospitalization_expense",
    "non_payable_items",
    "deductible_amount",
    "co_pay_amount",
    "total_claim_amount"
]

for column in money_columns:
    df[column] = (
        df[column]
        .astype(str)
        .str.replace("₹", "", regex=False)
        .str.replace(",", "", regex=False)
        .str.strip()
    )

    df[column] = pd.to_numeric(
        df[column],
        errors="coerce"
    )

for column in money_columns:
    cleaned_values = (
        df[column]
        .astype(str)
        .str.replace("₹", "", regex=False)
        .str.replace(",", "", regex=False)
        .str.strip()
    )

    df[column] = pd.to_numeric(
        cleaned_values,
        errors="coerce"
    )
# --------------------------------------------------
# 6. Convert dates
# --------------------------------------------------

df["policy_start_date"] = pd.to_datetime(
    df["policy_start_date"],
    errors="coerce"
)

df["claim_date"] = pd.to_datetime(
    df["claim_date"],
    errors="coerce"
)

# --------------------------------------------------
# 7. Convert binary columns into readable categories
# --------------------------------------------------

binary_columns = [
    "has_diabetes",
    "has_hypertension",
    "family_history_cardiac"
]

for column in binary_columns:
    df[column] = pd.to_numeric(
        df[column],
        errors="coerce"
    )

df["diabetes_status"] = df["has_diabetes"].map({
    1: "Yes",
    0: "No"
}).fillna("Unknown")

df["hypertension_status"] = df["has_hypertension"].map({
    1: "Yes",
    0: "No"
}).fillna("Unknown")

df["cardiac_history_status"] = (
    df["family_history_cardiac"]
    .map({
        1: "Yes",
        0: "No"
    })
    .fillna("Unknown")
)

# --------------------------------------------------
# 8. Missing-value report
# --------------------------------------------------

missing_report = pd.DataFrame({
    "missing_count": df.isna().sum(),
    "missing_percentage": (
        df.isna().mean() * 100
    ).round(2)
})

missing_report = missing_report[
    missing_report["missing_count"] > 0
].sort_values(
    "missing_count",
    ascending=False
)

print("\nMissing-value report:")
print(missing_report)

# --------------------------------------------------
# 9. Duplicate check
# --------------------------------------------------

print("\nDuplicate rows:", df.duplicated().sum())
print(
    "Duplicate policy IDs:",
    df["policy_id"].duplicated().sum()
)

# --------------------------------------------------
# 10. Create calculated columns
# --------------------------------------------------

df["policy_duration_days"] = (
    df["claim_date"] - df["policy_start_date"]
).dt.days

df["claim_year"] = df["claim_date"].dt.year
df["claim_month"] = df["claim_date"].dt.month_name()
df["claim_year_month"] = (
    df["claim_date"].dt.to_period("M").astype(str)
)

df["age_group"] = pd.cut(
    df["age"],
    bins=[17, 25, 35, 45, 55, 65, np.inf],
    labels=[
        "18-25",
        "26-35",
        "36-45",
        "46-55",
        "56-65",
        "66+"
    ]
)

df["bmi_category"] = pd.cut(
    df["bmi"],
    bins=[0, 18.5, 25, 30, np.inf],
    labels=[
        "Underweight",
        "Normal",
        "Overweight",
        "Obese"
    ],
    right=False
)

df["claim_utilization_percentage"] = np.where(
    df["sum_insured"] > 0,
    (
        df["total_claim_amount"]
        / df["sum_insured"]
    ) * 100,
    np.nan
)

df["settlement_ratio"] = np.where(
    df["hospital_bill_amount"] > 0,
    (
        df["total_claim_amount"]
        / df["hospital_bill_amount"]
    ) * 100,
    np.nan
)

df["expected_claim_amount"] = (
    df["hospital_bill_amount"]
    + df["pre_hospitalization_expense"]
    + df["post_hospitalization_expense"]
    - df["non_payable_items"]
    - df["deductible_amount"]
    - df["co_pay_amount"]
)

df["claim_difference"] = (
    df["total_claim_amount"]
    - df["expected_claim_amount"]
)

# --------------------------------------------------
# 11. Medical risk score
# --------------------------------------------------

df["medical_risk_score"] = (
    (df["has_diabetes"] == 1).astype(int)
    + (df["has_hypertension"] == 1).astype(int)
    + (df["family_history_cardiac"] == 1).astype(int)
    + (
        df["tobacco_usage"]
        .isin(["smoking", "chewing", "both"])
    ).astype(int)
    + (df["bmi"] >= 30).astype(int)
    + (df["stress_level_score"] >= 7).astype(int)
)

df["medical_risk_category"] = pd.cut(
    df["medical_risk_score"],
    bins=[-1, 1, 3, 6],
    labels=["Low Risk", "Medium Risk", "High Risk"]
)

# --------------------------------------------------
# 12. Data-quality flags
# --------------------------------------------------

analysis_date = pd.Timestamp("2026-11-18")

df["future_claim_flag"] = np.where(
    df["claim_date"] > analysis_date,
    "Future claim",
    "Valid date"
)

df["claim_above_insured_flag"] = np.where(
    df["total_claim_amount"] > df["sum_insured"],
    "Claim exceeds sum insured",
    "Within sum insured"
)

df["reconciliation_flag"] = np.where(
    df["claim_difference"].abs() > 1,
    "Mismatch",
    "Matched"
)

df["icu_stay_flag"] = np.where(
    df["icu_days"] > df["length_of_stay"],
    "Invalid ICU duration",
    "Valid"
)

# --------------------------------------------------
# 13. Overall KPIs
# --------------------------------------------------

total_claims = df["policy_id"].nunique()
total_claim_amount = df["total_claim_amount"].sum()
average_claim = df["total_claim_amount"].mean()
median_claim = df["total_claim_amount"].median()
total_hospital_bill = df["hospital_bill_amount"].sum()
average_stay = df["length_of_stay"].mean()

cashless_rate = (
    df["cashless_claim"].eq("yes").mean() * 100
)

icu_claim_rate = (
    df["icu_days"].gt(0).mean() * 100
)

print("\nOVERALL KPIs")
print("Total claims:", total_claims)
print("Total claim amount:", round(total_claim_amount, 2))
print("Average claim:", round(average_claim, 2))
print("Median claim:", round(median_claim, 2))
print("Total hospital bill:", round(total_hospital_bill, 2))
print("Average stay:", round(average_stay, 2))
print("Cashless rate:", round(cashless_rate, 2), "%")
print("ICU claim rate:", round(icu_claim_rate, 2), "%")

# --------------------------------------------------
# 14. Grouped analysis
# --------------------------------------------------

policy_analysis = (
    df.groupby("policy_type", dropna=False)
    .agg(
        total_claims=("policy_id", "count"),
        total_claim_amount=("total_claim_amount", "sum"),
        average_claim_amount=("total_claim_amount", "mean")
    )
    .sort_values(
        "total_claim_amount",
        ascending=False
    )
)

print("\nPolicy analysis:")
print(policy_analysis)

hospital_tier_analysis = (
    df.groupby("hospital_tier", dropna=False)
    .agg(
        total_claims=("policy_id", "count"),
        total_claim_amount=("total_claim_amount", "sum"),
        average_claim_amount=("total_claim_amount", "mean"),
        average_length_of_stay=("length_of_stay", "mean")
    )
    .sort_values(
        "total_claim_amount",
        ascending=False
    )
)

print("\nHospital-tier analysis:")
print(hospital_tier_analysis)

state_analysis = (
    df.groupby("state", dropna=False)
    .agg(
        total_claims=("policy_id", "count"),
        total_claim_amount=("total_claim_amount", "sum"),
        average_claim_amount=("total_claim_amount", "mean")
    )
    .sort_values(
        "total_claim_amount",
        ascending=False
    )
)

print("\nState analysis:")
print(state_analysis)

# --------------------------------------------------
# 15. Monthly trend
# --------------------------------------------------

monthly_trend = (
    df.groupby("claim_year_month")
    .agg(
        total_claims=("policy_id", "count"),
        total_claim_amount=("total_claim_amount", "sum"),
        average_claim_amount=("total_claim_amount", "mean")
    )
    .reset_index()
    .sort_values("claim_year_month")
)

print("\nMonthly trend:")
print(monthly_trend.head())

# --------------------------------------------------
# 16. Visualizations
# --------------------------------------------------

sns.set_theme(style="whitegrid")

plt.figure(figsize=(10, 6))
sns.barplot(
    data=hospital_tier_analysis.reset_index(),
    x="hospital_tier",
    y="total_claim_amount"
)
plt.title("Total Claim Amount by Hospital Tier")
plt.xlabel("Hospital Tier")
plt.ylabel("Total Claim Amount (INR)")
plt.xticks(rotation=20)
plt.tight_layout()
plt.show()

plt.figure(figsize=(10, 6))
sns.barplot(
    data=policy_analysis.reset_index(),
    x="policy_type",
    y="total_claim_amount"
)
plt.title("Total Claim Amount by Policy Type")
plt.xlabel("Policy Type")
plt.ylabel("Total Claim Amount (INR)")
plt.xticks(rotation=20)
plt.tight_layout()
plt.show()

top_states = state_analysis.head(10).reset_index()

plt.figure(figsize=(12, 6))
sns.barplot(
    data=top_states,
    x="total_claim_amount",
    y="state"
)
plt.title("Top States by Total Claim Amount")
plt.xlabel("Total Claim Amount (INR)")
plt.ylabel("State")
plt.tight_layout()
plt.show()

plt.figure(figsize=(12, 6))
sns.lineplot(
    data=monthly_trend,
    x="claim_year_month",
    y="total_claim_amount",
    marker="o"
)
plt.title("Monthly Medical Claim Trend")
plt.xlabel("Claim Month")
plt.ylabel("Total Claim Amount (INR)")
plt.xticks(rotation=90)
plt.tight_layout()
plt.show()

plt.figure(figsize=(10, 6))
sns.scatterplot(
    data=df,
    x="length_of_stay",
    y="total_claim_amount",
    hue="hospital_tier",
    alpha=0.6
)
plt.title("Length of Stay vs Total Claim Amount")
plt.xlabel("Length of Stay")
plt.ylabel("Total Claim Amount (INR)")
plt.tight_layout()
plt.show()

plt.figure(figsize=(10, 6))
sns.boxplot(
    data=df,
    x="medical_risk_category",
    y="total_claim_amount"
)
plt.title("Claim Amount by Medical Risk Category")
plt.xlabel("Medical Risk Category")
plt.ylabel("Total Claim Amount (INR)")
plt.tight_layout()
plt.show()

# --------------------------------------------------
# 17. Correlation heatmap
# --------------------------------------------------

correlation_columns = [
    "age",
    "annual_income_inr",
    "bmi",
    "alcohol_units_per_week",
    "stress_level_score",
    "sum_insured",
    "icu_days",
    "length_of_stay",
    "hospital_bill_amount",
    "pre_hospitalization_expense",
    "post_hospitalization_expense",
    "non_payable_items",
    "deductible_amount",
    "co_pay_amount",
    "total_claim_amount"
]

correlation_matrix = df[
    correlation_columns
].corr(numeric_only=True)

plt.figure(figsize=(14, 10))
sns.heatmap(
    correlation_matrix,
    annot=True,
    fmt=".2f",
    cmap="coolwarm",
    center=0
)
plt.title("Correlation Matrix")
plt.tight_layout()
plt.show()

# --------------------------------------------------
# 18. Export cleaned dataset
# --------------------------------------------------

df.to_csv(
    "medical_insurance_claims_cleaned.csv",
    index=False
)

print("\nCleaned dataset exported successfully.")        