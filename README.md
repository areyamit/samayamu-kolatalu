# timescale_db
Development code for all timescale db

## Steps to Create a New Release

### Create a New Version File
- Navigate to the **release/** folder.
- Check the latest version file — for example, if the latest is `V35.txt`, create a new file named `V36.txt`.
- The version number must be sequential. If you skip or reuse an existing number, the build script will fail.

### Add Changed SQL Files
- Open the new version file (e.g., `V36.txt`).
- Add the relative paths of all changed SQL files, one per line.

Example:
```text
api_endpoints/customer/api__get_customer_detailed_discharge_trend.sql
api_endpoints/system/api__get_system_detailed_soc_trend.sql
```

- For reference, check the format in `release/V35.txt`.

### uild and Verify the Release
Once your version file is ready, execute the build script with the version number as an argument:

```bash
./build_script.sh {version}
```

e.g:
```bash
./build_script.sh 36
```

After running the script:
- A new combined SQL file will appear under the **sql/** folder.
- The filename will follow the pattern:
  ```
  V36__deploy.sql
  ```
- This file contains all SQL scripts listed in `release/V36.txt`, concatenated and ready for deployment.

## Notes
- Always ensure SQL paths in the version file are correct and relative to the repo root.