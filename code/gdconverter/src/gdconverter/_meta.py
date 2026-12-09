from pathlib import Path

EXPORT_LEVEL_IGNORE_DIR = {"assets", "types"}

FILENAME_ASSET_TYPES = "asset_types.json"
FILENAME_LEVEL_INFO = "level_info.json"

SRC_DIR_RESOURCES = "raw"
SRC_DIR_LEVELS = "levels"

DST_DIR_LEVELS = "levels"
DST_DIR_ASSETS = "objects"
DST_DIR_RESOURCES = "raw"
DST_DIR_SCRIPTS = "scripts"
DST_DIR_STATIC = "static"


class Config:
    src_types: Path
    """JSON file that specifies all assets and their properties"""
    src_resources: Path
    """Directory of raw resources that will be copied over"""
    src_levels: Path
    """Directory of spatial jsons that will be converted to tscn"""

    dst_assets: Path
    """Directory of assets' tscns"""
    dst_scripts: Path
    """Directory of assets' gd scripts"""
    dst_resources: Path
    """Directory of assets' raw resources"""
    dst_levels: Path
    """Directory of converted tscns"""
    dst_static: Path
    """Directory of static assets' tscns"""

    level_info: Path
    """JSON file that specifies all levels"""


def get_configs(src: Path, dst: Path) -> Config:
    """Load configs from meta file and populate module variables"""

    config = Config()

    config.src_types = src / FILENAME_ASSET_TYPES
    config.src_resources = src / SRC_DIR_RESOURCES
    config.src_levels = src / SRC_DIR_LEVELS

    config.dst_assets = dst / DST_DIR_ASSETS
    config.dst_scripts = dst / DST_DIR_SCRIPTS
    config.dst_resources = dst / DST_DIR_RESOURCES
    config.dst_levels = dst / DST_DIR_LEVELS
    config.dst_static = dst / DST_DIR_STATIC

    config.level_info = src / FILENAME_LEVEL_INFO

    return config
