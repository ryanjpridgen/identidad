# identidad

## Function API authentication

Terraform creates an Entra application for the Function API. The production
GitHub Actions service principal (`ARM_CLIENT_ID`) is the only client allowed
by App Service Authentication. The Function App returns `401` for requests
without a valid Entra access token.

After `azure/login`, a workflow or other caller can request a token for the API
and send it as a bearer token:

```bash
api_token="$(az account get-access-token \
  --scope "api://${FUNCTION_API_CLIENT_ID}/.default" \
  --query accessToken --output tsv)"

curl --fail-with-body \
  -H "Authorization: Bearer ${api_token}" \
  "https://${FUNCTION_NAME}.azurewebsites.net/api/httpget"
```

`FUNCTION_API_CLIENT_ID` is the Terraform `function_api_client_id` output.
`FUNCTION_NAME` is the Function App name from the `azd` environment output.
