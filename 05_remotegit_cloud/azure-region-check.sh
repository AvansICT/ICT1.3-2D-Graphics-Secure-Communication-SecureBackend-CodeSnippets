#!/usr/bin/env bash
# Checks, per European region, whether you can create a free App Service plan (F1),
# a SQL server and a free Azure SQL Database (free offer).
# Everything is deleted right away. No paid resources are created:
# - F1 is the Free tier
# - a logical SQL server without a database costs nothing
# - the database uses --use-free-limit with AutoPause; if the free offer is
#   not available, creation fails instead of incurring costs

rg="region-test"
rgloc="${1:-westeurope}"   # optional: ./azure-region-check.sh <region-for-resource-group>

if ! az group create -n "$rg" -l "$rgloc" -o none; then
  echo "Creating resource group in '$rgloc' failed. Try another region: ./azure-region-check.sh <region>"
  exit 1
fi

pw="Tst-$RANDOM$RANDOM-Aa1!"
all=""
printf "%-22s %-5s %-5s\n" "REGION" "APP" "SQL"

for loc in $(az account list-locations --query "[?metadata.regionType=='Physical' && metadata.geographyGroup=='Europe'].name" -o tsv); do
  f1="FAIL"; sql="FAIL"

  if az appservice plan create -g "$rg" -n "f1-$loc" --sku F1 -l "$loc" -o none 2>/dev/null; then
    f1="OK"
    az appservice plan delete -g "$rg" -n "f1-$loc" --yes -o none
  fi

  srv="sqltest$RANDOM$RANDOM"
  if az sql server create -g "$rg" -n "$srv" -l "$loc" -u testadmin -p "$pw" -o none 2>/dev/null; then
    if az sql db create -g "$rg" -s "$srv" -n freetest \
         -e GeneralPurpose -f Gen5 -c 2 --compute-model Serverless \
         --use-free-limit --free-limit-exhaustion-behavior AutoPause \
         -o none 2>/dev/null; then
      sql="OK"
    fi
    # Deleting the server also deletes the database
    az sql server delete -g "$rg" -n "$srv" --yes -o none
  fi

  printf "%-22s %-5s %-5s\n" "$loc" "$f1" "$sql"
  [ "$f1" = "OK" ] && [ "$sql" = "OK" ] && all="$all $loc"
done

echo
echo "APP and SQL both OK in:${all:- (none)}"
az group delete -n "$rg" --yes --no-wait
