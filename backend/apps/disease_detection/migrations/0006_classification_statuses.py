from django.db import migrations, models


def rename_statuses(apps, schema_editor):
    DiseaseScan = apps.get_model("disease_detection", "DiseaseScan")
    DiseaseScan.objects.filter(inference_status="ACCEPTED").update(
        inference_status="CLASSIFIED"
    )
    DiseaseScan.objects.filter(inference_status="UNCERTAIN").update(
        inference_status="UNCLASSIFIED"
    )


def restore_statuses(apps, schema_editor):
    DiseaseScan = apps.get_model("disease_detection", "DiseaseScan")
    DiseaseScan.objects.filter(inference_status="CLASSIFIED").update(
        inference_status="ACCEPTED"
    )
    DiseaseScan.objects.filter(inference_status="UNCLASSIFIED").update(
        inference_status="UNCERTAIN"
    )


class Migration(migrations.Migration):
    dependencies = [("disease_detection", "0005_alter_diseasescan_crop")]

    operations = [
        migrations.RunPython(rename_statuses, restore_statuses),
        migrations.AlterField(
            model_name="diseasescan",
            name="inference_status",
            field=models.CharField(
                choices=[
                    ("CLASSIFIED", "Classified"),
                    ("UNCLASSIFIED", "Unclassified"),
                ],
                default="CLASSIFIED",
                max_length=12,
            ),
        ),
    ]
