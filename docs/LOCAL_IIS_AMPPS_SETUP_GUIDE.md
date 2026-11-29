# 🚀 Local Hosting Guide: Windows 10, IIS & AMPPS

This guide walks you through setting up and running the entire DQMS enterprise stack locally on **Windows 10** utilizing your existing **IIS** and **AMPPS** environment.

---

## 🏛️ Architecture & Port Mapping

| Layer | Component | Hosting Engine | Default Local Port / Address | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **Database** | MySQL 8.0+ | **AMPPS (MySQL)** | `127.0.0.1:3306` | User: `root`, Pwd: `mysql` |
| **Backend API** | .NET 8 Web API (`DNAQMSAPI`) | **IIS** | `http://localhost:5026` | In-process AspNetCoreModuleV2 |
| **Frontend** | Flutter Web SPA (`dqms_frontend`) | **IIS** | `http://localhost:80` (or `8080`) | URL Rewrite enabled |

```
                       [Browser User]
                              │
            ┌─────────────────┴─────────────────┐
            │                                   │
      Port 80 (or 8080)                     Port 5026
            ▼                                   ▼
   ┌──────────────────┐               ┌──────────────────┐
   │    IIS Server    │               │    IIS Server    │
   │ (Flutter Web SPA)│  ──────────►  │ (.NET 8 Web API) │
   └──────────────────┘   REST/JSON   └────────┬─────────┘
                                               │
                                           Port 3306
                                               ▼
                                      ┌──────────────────┐
                                      │   AMPPS MySQL    │
                                      │ (dnaqms Database)│
                                      └──────────────────┘
```

---

## ⚠️ Step 0: Resolve Port 80 Conflict (IIS vs AMPPS Apache)

By default, both **IIS** and **AMPPS Apache** attempt to bind to port `80`.

1. Open the **AMPPS Control Panel**.
2. **Stop Apache** (leave only the **MySQL** service running).
   * *Alternative:* If you need Apache active for other PHP projects, click **AMPPS Settings** -> **Change Apache Port** to `8081` so that IIS owns port `80`.
3. Verify IIS is running by executing in PowerShell:
   ```powershell
   Get-Service -Name W3SVC
   ```

---

## 🗄️ Step 1: Database Setup via AMPPS & SeederApp

1. Ensure **MySQL** is started in the **AMPPS Control Panel** (running on `127.0.0.1:3306`).
2. Verify connection settings in `DNAQMSAPI\DNAQMSAPI.Api\appsettings.json`:
   ```json
   "DatabaseSettings": {
     "DefaultConnectionName": "DefaultConnection",
     "Databases": [
       {
         "Name": "DefaultConnection",
         "Type": "MySQL",
         "ConnectionString": "Server=127.0.0.1;Port=3306;Database=dnaqms;Uid=root;Pwd=mysql;",
         "Timeout": 30,
         "UseSSL": false
       }
     ]
   }
   ```
   *(If your AMPPS root password is blank, change `Pwd=mysql;` to `Pwd=;`)*.

3. Run the automatic database migration and seeder:
   ```powershell
   cd e:\MySourceCodes\AntiGravity_Projects\WebAPIs\antigravity-enterprise
   dotnet run --project SeederApp
   ```
   `SeederApp` will:
   * Auto-create database `dnaqms` if it does not exist.
   * Execute schema tables (`01_Organization.sql`, `02_User.sql`, etc.).
   * Register all stored procedures (`12_Core_StoredProcs.sql`).
   * Seed core system data (`21_NexusCore_SeedData.sql`, `23_WorldLocationSeedData.sql`).

---

## ⚙️ Step 2: Install IIS Prerequisites

Before configuring IIS, ensure two required components are installed:

1. **ASP.NET Core Hosting Bundle (.NET 8.0)**
   * Download and install: [ASP.NET Core 8.0 Hosting Bundle for Windows](https://dotnet.microsoft.com/en-us/download/dotnet/8.0)
   * This provides the `AspNetCoreModuleV2` native IIS extension.
2. **IIS URL Rewrite Module**
   * Download and install: [IIS URL Rewrite 2.1](https://www.iis.net/downloads/microsoft/url-rewrite)
   * This is required so Flutter's client-side SPA routing (`/login`, `/admin/...`) does not throw 404 errors.
3. Restart IIS in an Administrator PowerShell:
   ```powershell
   net stop was /y
   net start w3svc
   ```

---

## 🌐 Step 3: Publish and Host the .NET 8 Web API (`DNAQMSAPI`)

### 1. Publish the Web API
Open PowerShell and publish the API in `Release` configuration:
```powershell
# Create physical publication folder
New-Item -ItemType Directory -Force -Path "C:\inetpub\dnaqms-api"

# Publish the .NET 8 API
dotnet publish "e:\MySourceCodes\AntiGravity_Projects\WebAPIs\antigravity-enterprise\DNAQMSAPI\DNAQMSAPI.Api\DNAQMSAPI.Api.csproj" -c Release -o "C:\inetpub\dnaqms-api"
```

### 2. Configure IIS Application Pool & Website
Open **IIS Manager** (`inetmgr`):

1. **Add Application Pool:**
   * In the left Connections pane, click **Application Pools**.
   * Click **Add Application Pool...** in the Actions panel.
   * **Name:** `DNAQMS_Api_Pool`
   * **.NET CLR Version:** Select **No Managed Code** (*essential for ASP.NET Core*)
   * **Managed pipeline mode:** `Integrated`
   * Click **OK**.
2. **Add Website:**
   * Right-click **Sites** -> **Add Website...**
   * **Site name:** `DNAQMS_API`
   * **Application pool:** `DNAQMS_Api_Pool`
   * **Physical path:** `C:\inetpub\dnaqms-api`
   * **Port:** `5026`
   * Click **OK**.
3. **Enable Development Mode / Swagger in IIS (Optional):**
   Open `C:\inetpub\dnaqms-api\web.config` and add the `ASPNETCORE_ENVIRONMENT` environment variable under `<aspNetCore>`:
   ```xml
   <aspNetCore processPath="dotnet" arguments=".\DNAQMSAPI.Api.dll" stdoutLogEnabled="false" stdoutLogFile=".\logs\stdout" hostingModel="inprocess">
     <environmentVariables>
       <environmentVariable name="ASPNETCORE_ENVIRONMENT" value="Development" />
     </environmentVariables>
   </aspNetCore>
   ```
4. **Test the API:**
   Navigate to:
   * Swagger Documentation: `http://localhost:5026/swagger`
   * Health status: `http://localhost:5026/api/v1/auth` (or any valid endpoint)

---

## 💻 Step 4: Build and Host the Flutter Web Frontend (`dqms_frontend`)

### 1. Build the Web Application
```powershell
cd e:\MySourceCodes\AntiGravity_Projects\WebAPIs\antigravity-enterprise\dqms_frontend

# Build the release web bundle
flutter build web --release
```
The compiled assets will be placed in `dqms_frontend\build\web`.

### 2. Copy Build to IIS Directory
```powershell
# Create destination directory
New-Item -ItemType Directory -Force -Path "C:\inetpub\dnaqms-frontend"

# Copy compiled files
Copy-Item -Path "e:\MySourceCodes\AntiGravity_Projects\WebAPIs\antigravity-enterprise\dqms_frontend\build\web\*" -Destination "C:\inetpub\dnaqms-frontend" -Recurse -Force
```

### 3. Verify Runtime Config
Check `C:\inetpub\dnaqms-frontend\assets\config.json` to ensure the API URL points to the IIS API site:
```json
{
  "apiBaseUrl": "http://localhost:5026",
  "apiV1Base": "http://localhost:5026/api/v1",
  "adminApiBase": "http://localhost:5026/api/v1/admin",
  "dqmsApiBase": "http://localhost:5026/api/v1/dqms",
  "authApiBase": "http://localhost:5026/api/v1/auth",
  "reportsApiBase": "http://localhost:5026/api/v1/reports",
  "organizationApiKey": "dnaqms_live_icqfweN6llup9Umrp5J3SDR58fA1mGRbxBUDENjiNNw",
  "organizationId": 1
}
```

### 4. Create `web.config` for SPA Routing & MIME Types
Create `C:\inetpub\dnaqms-frontend\web.config` with the following configuration:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
  <system.webServer>
    <rewrite>
      <rules>
        <rule name="Flutter Web SPA Rewrite" stopProcessing="true">
          <match url=".*" />
          <conditions logicalGrouping="MatchAll">
            <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
            <add input="{REQUEST_FILENAME}" matchType="IsDirectory" negate="true" />
          </conditions>
          <action type="Rewrite" url="/" />
        </rule>
      </rules>
    </rewrite>
    <staticContent>
      <remove fileExtension=".json" />
      <mimeMap fileExtension=".json" mimeType="application/json" />
      <remove fileExtension=".otf" />
      <mimeMap fileExtension=".otf" mimeType="font/otf" />
      <remove fileExtension=".ttf" />
      <mimeMap fileExtension=".ttf" mimeType="font/ttf" />
      <remove fileExtension=".wasm" />
      <mimeMap fileExtension=".wasm" mimeType="application/wasm" />
    </staticContent>
  </system.webServer>
</configuration>
```

### 5. Configure Frontend Site in IIS
In **IIS Manager**:
* **Option A (Port 80):**
  * Expand **Sites** -> Click **Default Web Site**.
  * Click **Basic Settings...** in the right pane.
  * Change **Physical path** to: `C:\inetpub\dnaqms-frontend`.
  * Set Application Pool to `DefaultAppPool` (ensure it has **No Managed Code**).
* **Option B (Separate Port, e.g. 8080):**
  * Right-click **Sites** -> **Add Website...**
  * Name: `DNAQMS_Frontend`
  * Physical Path: `C:\inetpub\dnaqms-frontend`
  * Port: `8080`

---

## 🧪 Step 5: Verification & Testing Checklist

- [ ] **AMPPS MySQL:** Verify database service is running on `127.0.0.1:3306`.
- [ ] **API Endpoints:** Browse to `http://localhost:5026/swagger` and verify Swagger UI loads.
- [ ] **Frontend Application:** Browse to `http://localhost` (or `http://localhost:8080`).
- [ ] **SPA Route Refresh:** Navigate to an internal route like `/login` or `/admin/roles` and press `F5` (browser refresh) — page should re-render cleanly without IIS 404 errors.
- [ ] **Login Integration:** Submit credentials in the login form to verify successful token creation from MySQL via the API.

---

## 🛠️ Troubleshooting Common Issues

### 1. HTTP 500.19 / HTTP 502.5 (Process Failure)
* **Cause:** Missing ASP.NET Core Hosting Bundle or IIS App Pool set to a .NET CLR version instead of **No Managed Code**.
* **Fix:** Open IIS -> Application Pools -> Select pool -> Basic Settings -> Set .NET CLR Version to **No Managed Code**. Run `dotnet --list-runtimes` to ensure `Microsoft.AspNetCore.App 8.0.x` is present.

### 2. HTTP 404.0 on Sub-routes in Flutter
* **Cause:** The IIS URL Rewrite Module is missing or `web.config` is absent in `C:\inetpub\dnaqms-frontend`.
* **Fix:** Install the [IIS URL Rewrite Module](https://www.iis.net/downloads/microsoft/url-rewrite) and restart IIS.

### 3. MySQL Connection Refused (`Unable to connect to any of the specified MySQL hosts`)
* **Cause:** AMPPS MySQL service is stopped, firewall blocked port 3306, or password mismatch.
* **Fix:** Ensure MySQL shows green in AMPPS control panel. Test login via phpMyAdmin (`http://localhost/phpmyadmin`). Verify `Uid=root;Pwd=...` in `appsettings.json`.

### 4. Port 80 Binding Failure in IIS
* **Cause:** AMPPS Apache or Skype/World Wide Web Publishing Service conflict.
* **Fix:** Stop Apache in AMPPS. Check what process is listening on port 80:
  ```powershell
  Get-NetTCPConnection -LocalPort 80 -State Listen
  ```
