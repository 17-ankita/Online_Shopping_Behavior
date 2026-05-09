import streamlit as st
import pandas as pd
import numpy as np
import plotly.express as px

# ---------------- PAGE CONFIG ----------------
st.set_page_config(
    page_title="Online Shopping Analytics Dashboard",
    page_icon="🛒",
    layout="wide"
)

# ---------------- CUSTOM CSS ----------------
st.markdown("""
<style>
.stApp {
    background: linear-gradient(to bottom right, #0f172a, #1e1b4b);
    color: white;
}

section[data-testid="stSidebar"] {
    background: #111827;
    border-right: 1px solid rgba(255,255,255,0.08);
}

h1 {
    color: #facc15 !important;
    font-weight: 800 !important;
}

h2, h3 {
    color: #f8fafc !important;
}

[data-testid="metric-container"] {
    background: linear-gradient(135deg, #312e81, #111827);
    border: 1px solid rgba(250,204,21,0.25);
    padding: 18px;
    border-radius: 18px;
    box-shadow: 0 4px 18px rgba(0,0,0,0.35);
}

[data-testid="metric-container"] label {
    color: #cbd5e1 !important;
}

[data-testid="metric-container"] div {
    color: white !important;
}

button[data-baseweb="tab"] {
    background: #1e293b !important;
    color: white !important;
    border-radius: 10px !important;
    margin-right: 8px !important;
    padding: 10px 18px !important;
}

button[data-baseweb="tab"][aria-selected="true"] {
    background: linear-gradient(135deg, #f59e0b, #facc15) !important;
    color: black !important;
}
</style>
""", unsafe_allow_html=True)

# ---------------- HELPER ----------------
def apply_theme(fig):
    fig.update_layout(
        template="plotly_dark",
        paper_bgcolor="rgba(0,0,0,0)",
        plot_bgcolor="rgba(0,0,0,0)",
        font=dict(color="white"),
        title_font=dict(color="white", size=20)
    )
    return fig

# ---------------- LOAD DATA ----------------
@st.cache_data
def load_data():
    df = pd.read_excel("online_shopping_analysis.xlsx")

    df["Returned"] = df["Returned?"].map({"Yes": True, "No": False})
    df["Cart_Abandoned"] = df["Cart Abandonment"].map({"Yes": True, "No": False})
    df["Is_Repeat"] = df["Repeat Customer"].map({"Yes": True, "No": False})

    df["Purchase_Date"] = pd.to_datetime(df["Purchase Date"])
    df["Delivery_Date"] = pd.to_datetime(df["Delivery Date"])
    df["Purchase_Month"] = df["Purchase_Date"].dt.month
    df["Purchase_Quarter"] = df["Purchase_Date"].dt.quarter
    df["Month_Name"] = df["Purchase_Date"].dt.strftime("%b")

    df["Revenue_Per_Page"] = df["Final Amount Paid (INR)"] / df["Pages Viewed"].replace(0, np.nan)
    df["Spend_Per_Min"] = df["Final Amount Paid (INR)"] / df["Session Duration (mins)"].replace(0, np.nan)

    return df

df = load_data()

# ---------------- SIDEBAR ----------------
st.sidebar.title("Shopping Analytics")
st.sidebar.write("Filter the dashboard")

platform_filter = st.sidebar.multiselect(
    "Select Platform",
    sorted(df["Platform"].unique()),
    default=sorted(df["Platform"].unique())
)

category_filter = st.sidebar.multiselect(
    "Select Product Category",
    sorted(df["Product Category"].unique()),
    default=sorted(df["Product Category"].unique())
)

city_filter = st.sidebar.multiselect(
    "Select Location",
    sorted(df["Location"].unique()),
    default=sorted(df["Location"].unique())
)

membership_filter = st.sidebar.multiselect(
    "Select Membership Type",
    sorted(df["Membership Type"].unique()),
    default=sorted(df["Membership Type"].unique())
)

filtered_df = df[
    (df["Platform"].isin(platform_filter)) &
    (df["Product Category"].isin(category_filter)) &
    (df["Location"].isin(city_filter)) &
    (df["Membership Type"].isin(membership_filter))
].copy()

# ---------------- HEADER ----------------
st.title("Online Shopping Analytics Dashboard")

st.markdown("""
This dashboard analyzes online shopping behavior across Indian e-commerce platforms.
It focuses on **sales performance, customer behavior, returns, cart abandonment, platform performance, and product category trends**.
""")

# ---------------- KPI SECTION ----------------
total_orders = len(filtered_df)
total_revenue = filtered_df["Final Amount Paid (INR)"].sum()
avg_order_value = filtered_df["Final Amount Paid (INR)"].mean() if total_orders > 0 else 0
return_rate = filtered_df["Returned"].mean() * 100 if total_orders > 0 else 0
cart_abandon_rate = filtered_df["Cart_Abandoned"].mean() * 100 if total_orders > 0 else 0
repeat_rate = filtered_df["Is_Repeat"].mean() * 100 if total_orders > 0 else 0

col1, col2, col3, col4, col5, col6 = st.columns(6)

col1.metric("Total Orders", total_orders)
col2.metric("Total Revenue", f"₹{total_revenue:,.0f}")
col3.metric("Avg Order Value", f"₹{avg_order_value:,.0f}")
col4.metric("Return Rate", f"{return_rate:.1f}%")
col5.metric("Cart Abandonment", f"{cart_abandon_rate:.1f}%")
col6.metric("Repeat Customers", f"{repeat_rate:.1f}%")

st.divider()

# ---------------- TABS ----------------
tab1, tab2, tab3, tab4, tab5 = st.tabs([
    "Overview",
    "Platform Analysis",
    "Customer Analysis",
    "Returns & Cart",
    "SQL Insights"
])

# ---------------- TAB 1 ----------------
with tab1:
    st.subheader("Overall Shopping Overview")

    col1, col2 = st.columns(2)

    with col1:
        category_sales = (
            filtered_df.groupby("Product Category")["Final Amount Paid (INR)"]
            .sum()
            .reset_index()
            .sort_values("Final Amount Paid (INR)", ascending=False)
        )

        fig = px.bar(
            category_sales,
            x="Product Category",
            y="Final Amount Paid (INR)",
            title="Revenue by Product Category",
            text_auto=".0f",
            color="Product Category"
        )
        fig.update_layout(xaxis_tickangle=-35)
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    with col2:
        monthly = (
            filtered_df.groupby("Month_Name")["Final Amount Paid (INR)"]
            .sum()
            .reset_index()
        )

        month_order = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                       "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        monthly["Month_Name"] = pd.Categorical(monthly["Month_Name"], categories=month_order, ordered=True)
        monthly = monthly.sort_values("Month_Name")

        fig = px.line(
            monthly,
            x="Month_Name",
            y="Final Amount Paid (INR)",
            title="Monthly Revenue Trend",
            markers=True
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    col3, col4 = st.columns(2)

    with col3:
        payment = filtered_df["Payment Method"].value_counts().reset_index()
        payment.columns = ["Payment Method", "Count"]

        fig = px.pie(
            payment,
            names="Payment Method",
            values="Count",
            title="Payment Method Distribution",
            hole=0.4
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    with col4:
        device = filtered_df["Device Used"].value_counts().reset_index()
        device.columns = ["Device Used", "Count"]

        fig = px.bar(
            device,
            x="Device Used",
            y="Count",
            title="Orders by Device",
            text="Count",
            color="Device Used"
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

# ---------------- TAB 2 ----------------
with tab2:
    st.subheader("Platform Performance Analysis")

    platform = (
        filtered_df.groupby("Platform")
        .agg(
            Orders=("Customer ID", "count"),
            Revenue=("Final Amount Paid (INR)", "sum"),
            AOV=("Final Amount Paid (INR)", "mean"),
            Avg_Rating=("Product Rating", "mean"),
            Return_Rate=("Returned", "mean"),
            Repeat_Rate=("Is_Repeat", "mean"),
            Avg_Delivery=("Delivery Days", "mean")
        )
        .reset_index()
    )

    platform["Return_Rate"] = (platform["Return_Rate"] * 100).round(1)
    platform["Repeat_Rate"] = (platform["Repeat_Rate"] * 100).round(1)
    platform["AOV"] = platform["AOV"].round(0)
    platform["Avg_Rating"] = platform["Avg_Rating"].round(2)
    platform["Avg_Delivery"] = platform["Avg_Delivery"].round(1)

    col1, col2 = st.columns(2)

    with col1:
        fig = px.bar(
            platform.sort_values("Revenue", ascending=False),
            x="Platform",
            y="Revenue",
            title="Platform-wise Revenue",
            text_auto=".0f",
            color="Platform"
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    with col2:
        fig = px.bar(
            platform.sort_values("Orders", ascending=False),
            x="Platform",
            y="Orders",
            title="Platform-wise Orders",
            text="Orders",
            color="Platform"
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    st.markdown("### Platform Scorecard")
    st.dataframe(platform, use_container_width=True)

# ---------------- TAB 3 ----------------
with tab3:
    st.subheader("Customer Segmentation Analysis")

    bins = [0, 25, 35, 45, 55, 100]
    labels = ["18-25", "26-35", "36-45", "46-55", "55+"]
    filtered_df["Age_Group"] = pd.cut(filtered_df["Age"], bins=bins, labels=labels)

    age_seg = (
        filtered_df.groupby("Age_Group", observed=True)
        .agg(
            Customers=("Customer ID", "count"),
            Avg_Spend=("Final Amount Paid (INR)", "mean"),
            Return_Rate=("Returned", "mean"),
            Repeat_Rate=("Is_Repeat", "mean"),
            Avg_Session=("Session Duration (mins)", "mean")
        )
        .reset_index()
    )

    age_seg["Return_Rate"] = (age_seg["Return_Rate"] * 100).round(1)
    age_seg["Repeat_Rate"] = (age_seg["Repeat_Rate"] * 100).round(1)
    age_seg["Avg_Spend"] = age_seg["Avg_Spend"].round(0)
    age_seg["Avg_Session"] = age_seg["Avg_Session"].round(1)

    col1, col2 = st.columns(2)

    with col1:
        fig = px.bar(
            age_seg,
            x="Age_Group",
            y="Avg_Spend",
            title="Average Spend by Age Group",
            text_auto=".0f",
            color="Age_Group"
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    with col2:
        gender = (
            filtered_df.groupby("Gender")["Final Amount Paid (INR)"]
            .mean()
            .reset_index()
        )

        fig = px.pie(
            gender,
            names="Gender",
            values="Final Amount Paid (INR)",
            title="Average Spend by Gender",
            hole=0.4
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    membership = (
        filtered_df.groupby("Membership Type")
        .agg(
            Customers=("Customer ID", "count"),
            Revenue=("Final Amount Paid (INR)", "sum"),
            Avg_Spend=("Final Amount Paid (INR)", "mean"),
            Avg_Rating=("Product Rating", "mean"),
            Return_Rate=("Returned", "mean")
        )
        .reset_index()
    )

    membership["Return_Rate"] = (membership["Return_Rate"] * 100).round(1)
    membership["Avg_Spend"] = membership["Avg_Spend"].round(0)
    membership["Avg_Rating"] = membership["Avg_Rating"].round(2)

    st.markdown("### Membership Type Analysis")
    st.dataframe(membership, use_container_width=True)

# ---------------- TAB 4 ----------------
with tab4:
    st.subheader("Returns and Cart Abandonment Analysis")

    col1, col2 = st.columns(2)

    with col1:
        return_reason = (
            filtered_df[filtered_df["Returned"] == True]["Return Reason"]
            .value_counts()
            .reset_index()
        )
        return_reason.columns = ["Return Reason", "Count"]

        fig = px.bar(
            return_reason,
            x="Return Reason",
            y="Count",
            title="Top Return Reasons",
            text="Count",
            color="Return Reason"
        )
        fig.update_layout(xaxis_tickangle=-35)
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    with col2:
        cart_device = (
            filtered_df.groupby("Device Used")["Cart_Abandoned"]
            .mean()
            .mul(100)
            .reset_index()
        )
        cart_device.columns = ["Device Used", "Cart Abandonment Rate"]

        fig = px.bar(
            cart_device,
            x="Device Used",
            y="Cart Abandonment Rate",
            title="Cart Abandonment by Device",
            text_auto=".1f",
            color="Device Used"
        )
        st.plotly_chart(apply_theme(fig), use_container_width=True)

    ret_cat = (
        filtered_df.groupby("Product Category")["Returned"]
        .mean()
        .mul(100)
        .reset_index()
    )
    ret_cat.columns = ["Product Category", "Return Rate"]

    fig = px.bar(
        ret_cat.sort_values("Return Rate", ascending=False),
        x="Product Category",
        y="Return Rate",
        title="Return Rate by Product Category",
        text_auto=".1f",
        color="Return Rate"
    )
    fig.update_layout(xaxis_tickangle=-35)
    st.plotly_chart(apply_theme(fig), use_container_width=True)

# ---------------- TAB 5 ----------------
with tab5:
    st.subheader("SQL-Based Business Insights")

    col1, col2 = st.columns(2)

    with col1:
        st.markdown("### Top 5 Product Categories by Revenue")
        top_cat = (
            filtered_df.groupby("Product Category")
            .agg(
                Orders=("Customer ID", "count"),
                Revenue=("Final Amount Paid (INR)", "sum"),
                Avg_Order_Value=("Final Amount Paid (INR)", "mean"),
                Return_Rate=("Returned", "mean")
            )
            .reset_index()
            .sort_values("Revenue", ascending=False)
            .head(5)
        )

        top_cat["Return_Rate"] = (top_cat["Return_Rate"] * 100).round(1)
        top_cat["Avg_Order_Value"] = top_cat["Avg_Order_Value"].round(0)
        st.dataframe(top_cat, use_container_width=True)

    with col2:
        st.markdown("### Top 5 Cities by Revenue")
        top_city = (
            filtered_df.groupby("Location")
            .agg(
                Orders=("Customer ID", "count"),
                Revenue=("Final Amount Paid (INR)", "sum"),
                AOV=("Final Amount Paid (INR)", "mean"),
                Cart_Abandonment=("Cart_Abandoned", "mean")
            )
            .reset_index()
            .sort_values("Revenue", ascending=False)
            .head(5)
        )

        top_city["Cart_Abandonment"] = (top_city["Cart_Abandonment"] * 100).round(1)
        top_city["AOV"] = top_city["AOV"].round(0)
        st.dataframe(top_city, use_container_width=True)

    st.markdown("### Platform × Category Revenue Heatmap")

    heatmap = (
        filtered_df.pivot_table(
            index="Platform",
            columns="Product Category",
            values="Final Amount Paid (INR)",
            aggfunc="sum",
            fill_value=0
        )
    )

    fig = px.imshow(
        heatmap,
        text_auto=".0f",
        title="Revenue Heatmap: Platform vs Product Category",
        color_continuous_scale="YlOrBr"
    )
    st.plotly_chart(apply_theme(fig), use_container_width=True)

# ---------------- DATASET VIEW ----------------
st.divider()

with st.expander("View Filtered Dataset"):
    st.dataframe(filtered_df, use_container_width=True)