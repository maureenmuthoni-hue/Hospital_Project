# Healthcare Analytics Dashboard – Power BI + PostgreSQL

This project delivers an operational and financial analytics dashboard built using
**PostgreSQL** and **Power BI**. The report provides appointment trends, doctor performance, and financial insights such as
billed, paid, and outstanding amounts.

---

## Data Sources & Connection Notes
- Source database: **PostgreSQL** (local or Aiven cloud)
- Mode: **Import**
- For Aiven connections:
  - SSL Mode: Require
  - CA certificate installed on gateway machine
  - Same host/port/user as used in Power BI Desktop
- For local PostgreSQL:
  - Requires On-Premises Data Gateway on any machine that can access the database  
  - Data source credentials must match those defined in the PBIX

## Data Model Overview
The dashboard uses a **star schema** consisting of:

### **Fact Tables**
- **Appointments Enriched**
  - appointment_id  
  - appointment_date  
  - status  
  - doctor_id  
  - specialization  
  - patient_id  
  - (joined context only)

- **Patient Balances**
  - patient_id  
  - total_billed  
  - total_paid  
  - total_outstanding  

### **Dimension Tables**
- **Date Table** (Power Query)
  - Year  
  - Month  
  - Month Name  
  - Quarter  
  - Week Number  
  - Day of Week Name  

- **Doctors**
- **Patients**

### **Relationships**
- Date[Date] → Appointments Enriched[Appointment Date]  
- Appointments Enriched[patient_id] → Patient Balances[patient_id]  
- Single-direction filtering from Date and Doctors into the fact tables

---

## Measures

- Total Appointments - counts every appoinntment record
```bash
Total Appointments = COUNTROWS('appointments_enriched')
```
- Total Cancellations - it filters the total to count only cancelled appointments. This measure reveals how many scheduled appointments never happened.
```bash
Total Cancellations = CALCULATE([Total Appointments], 'appointments_enriched'[Status]="Cancelled")
```
- Cancellation Rate - it expresses cancellations as a percentage of total appointments.
```bash
Cancellation Rate = DIVIDE([Total Cancellations],[Total Appointments])
```
- Total Billed - it sums all amounts billed to the patients. The **TREATAS** function creates a virtual relationship between the **appointments_enriched** and **patient_balances** tables, allowing financial data to filter by appointment context, for instance patient ID.
```bash
Total Billed = 
CALCULATE(
    SUM(patient_balances[Total Billed]),
    TREATAS(
        VALUES(appointments_enriched[Patient ID]),
        patient_balances[Patient ID]
    )
)
```
- Total Paid - it sums actual amount of money collected from the patients.
```bash
Total Paid = 
CALCULATE(
    SUM(patient_balances[Total Paid]),
    TREATAS(
        VALUES(appointments_enriched[Patient ID]),
        patient_balances[Patient ID]
    )
)
``` 
- Total Outstanding - it shows the money that is yet to be paid by the patients.
```bash
Total Outstanding = 
CALCULATE(
    SUM(patient_balances[Total Outstanding]),
    TREATAS(
        VALUES(appointments_enriched[Patient ID]),
        patient_balances[Patient ID]
    )
)
```
- Distinct Patients - it counts unique patients, not appointments that is, patient with 5 appointments still counts as 1.
```bash
Distinct Patients = DISTINCTCOUNT('appointments_enriched'[Patient ID])
```
- Avg Billing per Patient - it shows the average revenue generated per patient. 
```bash
Billing per Patient = DIVIDE([Total Billed],[Distinct Patients])
```
- Doctor-level Appointment Count & Cancellation Rate - Appoitments by Doctor calculates each doctor's total appointment count, ignoring other filters while the cancellation rate reveals which doctors experience the most cancellations.
```bash
Appointments by Doctor = CALCULATE([Total Appointments], ALLEXCEPT('appointments_enriched', 'appointments_enriched'[Doctor ID]))
```
```bash
Doctor Cancellation Rate = DIVIDE(CALCULATE([Total Cancellations], ALLEXCEPT('appointments_enriched', 'appointments_enriched'[Doctor ID])), [Appointments by Doctor])
```
- Cumulative Outstanding Amount - it indicates the total of outstanding balance over time. This shows how unpaid balances accumulate or decrease month by month. 
```bash
Cumulative Outstanding = 
CALCULATE(
    [Total Outstanding],
    FILTER(
        ALLSELECTED('Date'),
        'Date'[Date] <= MAX('Date'[Date])
    )
)
```  
- Cumulative Outstanding % - It indicates the outstanding balance as a percentage of total billed over time.
```bash
Cumulative Outstanding % = 
DIVIDE(
    [Cumulative Outstanding],
    CALCULATE(
        [Total Billed],
        FILTER(
            ALLSELECTED('Date'),
            'Date'[Date] <= MAX('Date'[Date])
        )
    ),
    0
) * 100
```

---

## Screenshots
Model Diagram  
![alt text](images/relationship.png)

Executive Summary
![alt text](images/executive_summary.png)

Appointment Analysis
![alt text](images/appointment_analysis.png)

Financial Analysis
![alt text](images/financial_analysis.png)
---


## Refresh Configuration (Power BI Service)
- Publish PBIX to workspace
- Set up **On-Premises Data Gateway**
- Add PostgreSQL data source using same:
  - Host
  - Port
  - Database
  - Username
- Map dataset to gateway
- Schedule automatic refresh (daily or hourly)
- Assigment published to the Power BI service
![alt text](images/powerBI_service.png)


