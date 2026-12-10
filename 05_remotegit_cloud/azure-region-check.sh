# Azure region check (App Service F1 + Azure SQL)
#
# Purpose: if your deployment fails with one of these errors, you are not
# allowed to create that resource in that region:
#   - "SubscriptionIsOverQuotaForSku"                -> App Service (F1)
#   - "Subscriptions are restricted from provisioning
#      in this region"                               -> Azure SQL
# This script tests all European regions and shows, per region, whether
# App Service F1 and Azure SQL are available. Nothing is charged and
# everything is cleaned up afterwards. No database is created, so your free
# SQL region is not locked in.
#
# Usage: open Cloud Shell in portal.azure.com (>_ icon top right,
# choose Bash), copy this entire file, paste it and press Enter.
# Duration: about 15-30 minutes.
#
# Result:
#   - Region with F1 OK and SQL OK: create your resource group in that region
#     and leave sqlLocation empty.
#   - No region with both OK: create your resource group in a region with
#     APP OK and set sqlLocation to a region with SQL OK.

az account set --subscription "Azure for Students"
echo "Active subscription: $(az account show --query name -o tsv)"
echo

az group create -n region-test -l westeurope -o none
pw="Tst-$RANDOM$RANDOM-Aa1!"
both=""
printf "%-22s %-5s %-5s\n" "REGION" "APP" "SQL"
for loc in $(az account list-locations --query "[?metadata.regionType=='Physical' && metadata.geographyGroup=='Europe'].name" -o tsv); do
  f1="FAIL"; sql="FAIL"
  if az appservice plan create -g region-test -n "f1-$loc" --sku F1 -l $loc -o none 2>/dev/null; then
    f1="OK"
    az appservice plan delete -g region-test -n "f1-$loc" --yes -o none
  fi
  srv="sqltest$RANDOM$RANDOM"
  if az sql server create -g region-test -n $srv -l $loc -u testadmin -p "$pw" -o none 2>/dev/null; then
    sql="OK"
    az sql server delete -g region-test -n $srv --yes -o none
  fi
  printf "%-22s %-5s %-5s\n" "$loc" "$f1" "$sql"
  [ "$f1" = "OK" ] && [ "$sql" = "OK" ] && both="$both $loc"
done
echo
echo "APP and SQL both OK in:${both:- (none)}"
az group delete -n region-test --yes --no-wait
