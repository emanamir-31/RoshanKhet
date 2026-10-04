# Disease validation report

**Status: BLOCKED — no held-out labeled test split was found.**

The repository was searched for `training_output/splits/test.csv`, a labeled test directory, and equivalent dataset artifacts. None is present. No accuracy, coverage, rejection, class, threshold, or confusion metrics can be calculated honestly without labeled images.

Restore the original split and run:

```powershell
python tools/disease_training/validate_model.py --test-csv <path-to-test.csv> --data-root <image-root>
```

Alternatively, use `--test-dir <directory>` where each immediate subdirectory is a manifest class.

This evaluator validates only the closed-set wheat disease classifier. It does not validate non-wheat or out-of-distribution rejection.
