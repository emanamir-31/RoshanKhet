import json
import os
import subprocess
import sys


def production_config(**overrides):
    env = {**os.environ, "DJANGO_SECRET_KEY": "test-only-" + "abcdef0123456789" * 4,
           "CORS_ALLOW_ALL_ORIGINS": "True", "CORS_ALLOWED_ORIGINS": "https://app.example.com",
           "CSRF_TRUSTED_ORIGINS": "https://app.example.com", "ALLOWED_HOSTS": "api.example.com",
           "RENDER_EXTERNAL_HOSTNAME": "example-backend.onrender.com",
           "DATABASE_URL": "postgresql://app:fake@database.neon.tech/app?sslmode=require",
           "FIREBASE_AUTH_EMULATOR_HOST": "", "FIREBASE_PROJECT_ID": "roshan-khet",
           "WEATHER_PROVIDER": "open_meteo", "STORAGE_BACKEND": "django.core.files.storage.FileSystemStorage",
           **overrides}
    return subprocess.run([sys.executable, "-c", "import json; import config.settings.production as s; "
        "print(json.dumps({'cors_all':s.CORS_ALLOW_ALL_ORIGINS,'debug':s.DEBUG,'hosts':s.ALLOWED_HOSTS,"
        "'static_root':str(s.STATIC_ROOT),'static_storage':s.STORAGES['staticfiles']['BACKEND'],"
        "'middleware':s.MIDDLEWARE,'db_ssl':s.DATABASES['default']['OPTIONS'].get('sslmode'),"
        "'server_cursors_disabled':s.DATABASES['default']['DISABLE_SERVER_SIDE_CURSORS'],"
        "'storage':s.STORAGES['default']}))"], env=env, capture_output=True, text=True)


def test_production_ignores_development_cors_and_configures_static_and_neon():
    result = production_config()
    assert result.returncode == 0, result.stderr
    data = json.loads(result.stdout)
    assert data['cors_all'] is False and data['debug'] is False
    assert 'example-backend.onrender.com' in data['hosts']
    assert data['static_root'].endswith('staticfiles')
    assert data['static_storage'] == 'whitenoise.storage.CompressedManifestStaticFilesStorage'
    assert data['middleware'][1] == 'whitenoise.middleware.WhiteNoiseMiddleware'
    assert data['db_ssl'] == 'require' and data['server_cursors_disabled']


def test_production_rejects_known_default_and_placeholder_secrets():
    for secret in ['unsafe-development-only-key-change-this-before-deploying', 'replace-with-a-long-random-secret', 'x' * 70]:
        result = production_config(DJANGO_SECRET_KEY=secret)
        assert result.returncode != 0 and 'DJANGO_SECRET_KEY' in result.stderr


def test_production_rejects_wildcard_hosts_and_insecure_origins():
    for override in [{'ALLOWED_HOSTS': '*'}, {'CORS_ALLOWED_ORIGINS': 'http://app.example.com'},
                     {'CSRF_TRUSTED_ORIGINS': 'https://*.example.com'},
                     {'DATABASE_URL': 'postgresql://app:fake@database.neon.tech/app?sslmode=disable'}]:
        assert production_config(**override).returncode != 0


def test_durable_storage_uses_private_signed_urls_and_unique_filenames():
    result = production_config(STORAGE_BACKEND='storages.backends.s3.S3Storage', S3_BUCKET_NAME='test-media',
                               S3_ENDPOINT_URL='https://objects.example.com')
    assert result.returncode == 0, result.stderr
    options = json.loads(result.stdout)['storage']['OPTIONS']
    assert options['bucket_name'] == 'test-media'
    assert options['querystring_auth'] is True and options['default_acl'] is None
    assert options['file_overwrite'] is False
    assert options['addressing_style'] == 'path'
    assert options['signature_version'] == 's3v4'


def test_neon_sdk_environment_names_configure_storage_endpoint_and_region():
    result = production_config(STORAGE_BACKEND='storages.backends.s3.S3Storage', S3_BUCKET_NAME='test-media',
        S3_ENDPOINT_URL='', S3_REGION_NAME='', AWS_ENDPOINT_URL_S3='https://objects.example.com', AWS_REGION='us-east-2')
    assert result.returncode == 0, result.stderr
    options = json.loads(result.stdout)['storage']['OPTIONS']
    assert options['signature_version'] == 's3v4'
    assert options['endpoint_url'] == 'https://objects.example.com'
    assert options['region_name'] == 'us-east-2'
