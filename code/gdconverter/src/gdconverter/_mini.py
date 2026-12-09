"""Inspired by v1.5 sha 05cdc87 https://github.com/dfanz0r/PortalSpatialMinifier under MIT License"""

from decimal import Decimal
from typing import Any


class MinifyConfig:
    shorten_id: bool = True
    remove_name: bool = True
    decimal_precision: int = 3


def minify_level_json(level: dict[str, Any], config: MinifyConfig) -> dict[str, Any]:
    dynamic_layer = {k: v for k, v in level.items() if k == "Portal_Dynamic"}
    objects: list[dict[str, Any]] = dynamic_layer["Portal_Dynamic"]

    id_to_sid: dict[str, str] = {obj["id"]: "" for obj in objects}
    for i, id in enumerate(id_to_sid):
        id_to_sid[id] = _create_sid(i)

    for object in objects:
        if config.remove_name and "name" in object:
            del object["name"]  # debug only
        _round_decimals(object, config.decimal_precision)

        if config.shorten_id:
            object["id"] = _replace_id_with_sid(object.get("id", ""), id_to_sid)

            linked_props = object.get("linked", [])
            for linked_prop in linked_props:
                prop_value: str | list[str] = object.get(linked_prop, "")
                if isinstance(prop_value, list):
                    prop_value = [_replace_id_with_sid(item, id_to_sid) for item in prop_value]
                elif isinstance(prop_value, str):
                    prop_value = _replace_id_with_sid(prop_value, id_to_sid)
                else:
                    raise ValueError(f"Linked property {linked_prop} should only ever be str or list[str]")
                object[linked_prop] = prop_value

    level = {**dynamic_layer}
    return level


def _round_decimals(value: Any, decimal_precision: int) -> Any:
    if isinstance(value, dict):
        for key, val in value.items():
            value[key] = _round_decimals(val, decimal_precision)
        return value
    elif isinstance(value, list):
        for i, val in enumerate(value):
            value[i] = _round_decimals(val, decimal_precision)
        return value
    elif isinstance(value, Decimal):
        rounded = round(value, decimal_precision)
        normalized = rounded.normalize()
        exponent = normalized.as_tuple().exponent
        if isinstance(exponent, int) and exponent > 0:
            normalized = normalized.quantize(Decimal(1))
        return normalized
    return value


def _create_sid(counter: int) -> str:
    # 0 starts at a
    counter += 1
    sid = ""
    while counter > 0:
        counter -= 1
        sid = chr(ord("a") + counter % 26) + sid
        counter //= 26
    return sid


def _replace_id_with_sid(id: str, id_to_sid: dict[str, str]) -> str:
    if id == "":
        raise ValueError("Cannot convert an id of empty string")
    sid = id_to_sid.get(id, "")
    if sid == "":
        raise ValueError(f"No sid found for id {id}")
    return sid
