# DentaSuite
### A Flutter-Based Dental Clinic Management System with AWS Cloud Integration

DentaSuite is a dental clinic management system designed to help dental professionals organize and manage clinic operations through a centralized digital platform. It provides tools for managing patient records, medical histories, dental treatments, procedures, appointments, and dental charts.

The system consists of a **Flutter-based mobile application** for clinic staff and a **static web-based Admin Portal** for administrative account management. Both interfaces communicate with a cloud-based backend powered by Amazon Web Services (AWS).

---

## Table of Contents

- [Project Overview](#project-overview)
- [Key Features](#key-features)
- [User Roles](#user-roles)
- [Technology Stack](#technology-stack)
- [System Architecture](#system-architecture)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Backend Configuration](#backend-configuration)
- [Limitations](#limitations)
- [Contributors](#contributors)
- [Repository](#repository)

---

## Project Overview

Traditional dental clinics often rely on manual documentation to maintain patient information, medical histories, treatment records, and appointment schedules. These processes can become time-consuming and difficult to manage as patient records increase.

DentaSuite addresses these challenges by providing a digital platform that centralizes essential dental clinic operations.

The project aims to:
- Organize patient information and medical records.
- Maintain accurate dental treatment and procedure histories.
- Provide an interactive dental chart for recording tooth conditions.
- Simplify appointment scheduling and management.
- Support administrative operations through role-based access.
- Improve accessibility and organization of clinic records through cloud integration.

## Key Features

### 1. Authentication and Account Management
- Secure staff login.
- Password verification through the backend.
- Role-based access to application features.
- Profile management and password changes.

### 2. Patient Management
- View and manage patient records.
- Register new patients.
- Retrieve and update patient information.
- Access individual patient profiles and details.

### 3. Medical History Management
- Store and manage patient medical backgrounds.
- Review medical information before consultations and treatments.
- Maintain centralized medical history records.

### 4. Treatment Management
- Create and maintain patient treatment records.
- View, edit, and delete treatment entries.
- Track treatment progress through different statuses.
- Review previous treatments for individual patients.

### 5. Procedure Management
- Maintain a catalog of dental procedures offered by the clinic.
- Add, edit, and delete procedure entries.
- Integrate procedure information with appointment scheduling and treatment records.

### 6. Interactive Tooth Chart
- Display a visual representation of a patient's teeth.
- Record dental conditions and tooth status.
- Document treated tooth surfaces.
- Support dental assessment and record-keeping.

### 7. Appointment Scheduling
- View appointments through a calendar interface.
- Create new patient appointments.
- Reschedule and cancel appointments.
- Record appointment details and selected dental procedures.

### 8. Admin Portal
- Provide a separate administrative interface.
- Display clinic dashboard statistics.
- View and manage staff accounts.
- Add, edit, search, and delete staff records.
- Update administrator profile information and passwords.

---

## User Roles

DentaSuite implements role-based access to organize system responsibilities.

| User Role | Responsibilities |
|---|---|
| Administrator | Oversees clinic operations and accesses authorized patient, treatment, and procedure records. |
| Dentist | Reviews patient records, performs consultations, documents treatments, and manages dental information. |
| Dental Assistant | Assists with patient registration, updating patient information, and maintaining dental records. |
| Super Admin | Manages staff accounts and administrative information through the Admin Portal. |

The available features and permissions depend on the user's assigned role.

---

## Technology Stack

### Mobile Application

| Technology | Purpose |
|---|---|
| Flutter | Mobile application framework |
| Dart | Primary programming language |
| Visual Studio Code | Development environment |

### Static Admin Portal

| Technology | Purpose |
|---|---|
| HTML | Website structure |
| CSS | Styling and layout |
| JavaScript | Client-side functionality and API communication |
| Amazon S3 | Static website hosting |

### Backend and Cloud Infrastructure

| AWS Service / Technology | Purpose |
|---|---|
| Amazon API Gateway | Exposes REST API endpoints and routes requests |
| AWS Lambda | Executes backend operations and business logic |
| Python | Backend programming language |
| Boto3 | Python library for interacting with AWS services |
| Amazon DynamoDB | Stores application records |
| Amazon CloudWatch | Monitors backend execution and logs |
| AWS IAM | Manages permissions for AWS resources |

---

## System Architecture

DentaSuite follows a cloud-based, serverless architecture.

The Flutter mobile application and static Admin Portal communicate with the backend through Amazon API Gateway. API requests are forwarded to AWS Lambda functions, which process the requests and interact with Amazon DynamoDB.

### Application Flow

1. Users interact with the Flutter mobile application or Admin Portal.
2. The frontend sends HTTP requests to Amazon API Gateway.
3. API Gateway routes requests to the corresponding AWS Lambda functions.
4. Lambda functions process requests, perform validation, and execute business logic.
5. Boto3 allows Lambda functions to access and manage DynamoDB records.
6. The backend returns responses to the frontend.

### Architecture Components

- **Frontend:** Flutter mobile application and static Admin Portal.
- **API Layer:** Amazon API Gateway REST API.
- **Backend:** AWS Lambda functions using Python and Boto3.
- **Database:** Amazon DynamoDB.
- **Web Hosting:** Amazon S3.
- **Monitoring:** Amazon CloudWatch.

---

## Getting Started

### Prerequisites

Before running the mobile application, ensure that you have installed:

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Dart SDK](https://dart.dev/get-dart)
- [Visual Studio Code](https://code.visualstudio.com/) or Android Studio
- Android Emulator or a physical Android device
- Git

### 1. Clone the Repository

```bash
git clone https://github.com/chieelo/Group1_DentaSuite_Project2026.git
```

### 2. Navigate to the Flutter Project

```bash
cd Group1_DentaSuite_Project2026/dentasuite
```

Make sure that you are inside the directory containing `pubspec.yaml`.

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Check Flutter Configuration

```bash
flutter doctor
```

Resolve any missing dependencies or configuration requirements reported by Flutter.

### 5. Run the Application

Connect an Android device or start an emulator, then execute:

```bash
flutter run
```

The DentaSuite mobile application should launch on your selected device.

---

## Running the Admin Portal

The Admin Portal is a static website built using HTML, CSS, and JavaScript.

To run it locally:

1. Navigate to the Admin Portal directory.
2. Open the main HTML file using a local development server or browser.
3. Ensure that the API configuration points to the appropriate backend endpoint.
4. Access the website through the local server or browser.

For cloud deployment, the website is designed to be hosted using Amazon S3 Static Website Hosting.

---

## Backend Configuration

DentaSuite uses an AWS-hosted REST API to connect its frontend applications to the backend.

### API Endpoint

The development API endpoint is:

```text
https://3c64tbzmtd.execute-api.ap-southeast-2.amazonaws.com/dev
```

### Main Backend Services

- **API Gateway:** Receives and routes frontend requests.
- **AWS Lambda:** Processes authentication, patient management, treatment records, appointments, and other application operations.
- **DynamoDB:** Stores patient, account, medical, dental, appointment, and treatment information.
- **S3:** Hosts the static Admin Portal.
- **CloudWatch:** Provides logs for monitoring and troubleshooting.

The application requires an active internet connection to communicate with its cloud backend.

---

## Limitations

The current scope of DentaSuite has the following limitations:

- Patients cannot directly log in to the application.
- Billing, payment processing, and insurance management are not included.
- The interactive tooth chart focuses on adult teeth.
- An internet connection is required to access cloud-based features.
- Offline functionality is not supported.
- The system is designed for single-branch dental clinics.
- Direct integration with dental equipment, such as digital X-ray machines, is not included.

---

## Contributors

**Group 1 — Academic Year 2026–2027**

1. Awit, Julia Theressa
2. Borromeo, Elisha Sophia
3. Cesista, Kristen Jelaena
4. Cobarrubias, Ivan
5. Dela Rosa, Roland
6. Deloyola, Jhen Reyniel
7. Mayo, Zyann Lynn
8. Mercado, Consuelo
9. Quijano, Julian Philip
10. Tagaytay, Gabriel

---

## Repository

**GitHub Repository:**  
https://github.com/chieelo/Group1_DentaSuite_Project2026.git

---
