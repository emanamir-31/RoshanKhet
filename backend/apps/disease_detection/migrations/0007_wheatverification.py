from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [('disease_detection', '0006_classification_statuses')]
    operations = [
        migrations.CreateModel(
            name='WheatVerification',
            fields=[
                ('fingerprint', models.CharField(max_length=64, primary_key=True, serialize=False)),
                ('classification', models.CharField(choices=[('WHEAT', 'Wheat'), ('NOT_WHEAT', 'Not wheat'), ('UNCERTAIN', 'Uncertain')], max_length=9)),
                ('model_version', models.CharField(max_length=100)),
                ('created_at', models.DateTimeField(auto_now_add=True)),
            ],
        ),
    ]
