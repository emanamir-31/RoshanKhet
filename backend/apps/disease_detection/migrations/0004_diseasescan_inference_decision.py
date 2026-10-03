from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [("disease_detection", "0003_alter_diseasescan_options_diseasescan_disease_and_more")]

    operations = [
        migrations.AddField(model_name="diseasescan", name="alternatives", field=models.JSONField(blank=True, default=list)),
        migrations.AddField(model_name="diseasescan", name="decision_threshold", field=models.DecimalField(blank=True, decimal_places=4, max_digits=5, null=True)),
        migrations.AddField(model_name="diseasescan", name="inference_status", field=models.CharField(choices=[("ACCEPTED", "Accepted"), ("UNCERTAIN", "Uncertain")], default="ACCEPTED", max_length=12)),
    ]
