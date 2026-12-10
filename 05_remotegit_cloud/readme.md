# Setup your free Azure Environment 🚀
You can deploy [this script](./azure/azure_arm_free_app_and_database.json) directly using the Azure Portal: 
1. Navigate to: [Deploy a custom template](https://portal.azure.com/#create/Microsoft.Template)  
2. Load file or 'Build your own' and copy paste
3. Create (or choose) Resource Group
4. Provide the required parameters:  
   - Student Number 👈 Will be used to prefix the resource names
   - SQL Administrator Credentials 
   - The Home IP address you would like to allow to access the resources (you can add more in the portal)
5. Press Create

After the deployment has succeeded, navigate to output parameters and save these values. You need them later when you setup the GitHub Workflow.

** Notes **
- The free **SQL Server database** is **not available** in every region. Please choose a less congested region. Azure doesn't show which regions have capacity, but you can test it yourself with [azure-region-check.sh](./azure-region-check.sh):
  - Use it when your deployment fails with `SubscriptionIsOverQuotaForSku` (App Service F1) or `Subscriptions are restricted from provisioning in this region` (Azure SQL).
  - Open Cloud Shell in the Azure Portal (`>_` icon top right, choose **Bash**), paste the whole script and press Enter. It takes about 15-30 minutes.
  - For every European region, it tries to create an F1 App Service plan and an (empty) SQL server, then deletes them again. This costs nothing, and because no database is created, your free SQL offer is not used up.
  - If a region shows **F1 OK** and **SQL OK**, create your resource group there and leave `sqlLocation` empty. If no region has both, create the resource group in a region with **F1 OK** and set `sqlLocation` to a region with **SQL OK**.
- The SQL Server **uses SQL Authentication only**, as setting up Entra ID authentication through ARM templates is not straightforward.  

# GitHub Workflow Demystified
The [GitHub workflow in the starter template repository](https://github.com/AvansICT/ICT1.3-2D-Graphics-Secure-Communication-SecureBackend-StarterTemplate/blob/main/.github/workflows/github_workflow_simplified.yaml) takes the outputs from the Azure ARM template and the API project folder and uses it to create a simple CI/CD workflow through GitHub actions.

The following secrets are required to run this worflow
* AZURE_WEBAPP_NAME 👉 The name of the web application in Azure (output from the ARM template)
* AZURE_WEBAPP_PUBLISH_PASSWORD 👉 The publishing user password (output from the ARM template)
* AZURE_WEBAPP_PUBLISH_USERNAME 👉 The publishing user name (output from the ARM template)
* WEBAPI_PROJECT_FOLDER 👉 The name of the project that needs to be published

The secrets are used to construct a publishing profile. Unfortunately it is not possible to extract the full publish profile through the ARM template.

** Notes **
* It checks if the secrets are available, if not, cancels the flow
* It defaults to DOTNET_CORE_VERSION: 10.0.x so it expects a .NET 10 project

# Connect the Web API to the Azure SQL database
Don't let your application log in with the SQL administrator account. Create a separate database user with only the rights it needs, and give the Web API that user's connection string.

## 1. Create a contained SQL database user
Open the database in your SQL Management Studio, go to **Query editor**, log in with the SQL administrator credentials and execute the script below. Replace `(a safe password here)` with a strong password.

```sql
CREATE USER MY_APPLICATION_USER WITH PASSWORD = '(a safe password here)'

EXEC sp_addrolemember 'db_datawriter', 'MY_APPLICATION_USER';
EXEC sp_addrolemember 'db_datareader', 'MY_APPLICATION_USER';
-- Uncomment this line if you would like the user to have full database administrator rights
-- EXEC sp_addrolemember 'db_owner', 'MY_APPLICATION_USER'
```

This creates a *contained* user: it only exists in this database, and it can only read and write data.

## 2. Set the connection string as an environment variable
In the Azure Portal, open your App Service and go to **Settings** > **Environment variables**. Add an app setting named `SqlConnectionString` with the value below, then press **Apply**.

```
Server=tcp:avansict(studentnummer).database.windows.net,1433;Initial Catalog=db(studentnummer);Persist Security Info=False;User ID=MY_APPLICATION_USER;Password=(a safe password here);MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;
```

Replace:
- `(studentnummer)` (twice) 👉 your student number, as used in the ARM template
- `(a safe password here)` 👉 the password from step 1
