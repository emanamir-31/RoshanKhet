from types import SimpleNamespace
from unittest.mock import Mock

import pytest
from rest_framework.exceptions import ValidationError

from apps.farms.models import Farm
from apps.farms.views import FarmViewSet
from apps.crops.models import Crop
from apps.crops.views import CropViewSet
from apps.crops.serializers import CropSerializer
from apps.disease_detection.models import DiseaseScan
from apps.disease_detection.views import HistoryView, ScanDetailView


@pytest.mark.parametrize("view_class,model,owner_field", [
    (FarmViewSet, Farm, "owner"),
    (CropViewSet, Crop, "farm__owner"),
    (HistoryView, DiseaseScan, "farmer"),
    (ScanDetailView, DiseaseScan, "farmer"),
])
@pytest.mark.parametrize("role", ["ADMIN", "SUPER_ADMIN", "FARMER"])
def test_admins_see_all_agriculture_records_and_farmers_remain_scoped(monkeypatch, view_class, model, owner_field, role):
    queryset = Mock()
    monkeypatch.setattr(model.objects, "select_related", Mock(return_value=queryset))
    user = SimpleNamespace(role=role, id=17)
    view = view_class()
    view.request = SimpleNamespace(user=user)
    result = view.get_queryset()
    if role in ("ADMIN", "SUPER_ADMIN"):
        assert result is queryset
        queryset.filter.assert_not_called()
    else:
        queryset.filter.assert_called_once_with(**{owner_field: user})
        assert result is queryset.filter.return_value


@pytest.mark.parametrize("role,user_id,allowed", [
    ("ADMIN", 17, True), ("SUPER_ADMIN", 17, True),
    ("FARMER", 17, False), ("FARMER", 1, True),
])
def test_crop_farm_validation_matches_admin_and_owner_scope(role, user_id, allowed):
    serializer = CropSerializer(context={"request": SimpleNamespace(user=SimpleNamespace(role=role, id=user_id))})
    farm = SimpleNamespace(owner_id=1)
    if allowed:
        assert serializer.validate_farm(farm) is farm
    else:
        with pytest.raises(ValidationError):
            serializer.validate_farm(farm)
