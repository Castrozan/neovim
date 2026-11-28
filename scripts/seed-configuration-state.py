import errno
import shutil
import stat
import sys
from pathlib import Path
from tempfile import TemporaryDirectory


def seed(state_directory, pinned_asset, previous_asset, destination):
    if destination.exists():
        return

    previous_asset = previous_asset.resolve()
    source = pinned_asset
    if previous_asset.exists() and not previous_asset.is_relative_to(
        state_directory.resolve()
    ):
        source = previous_asset

    state_directory.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=state_directory) as temporary_directory:
        staged_directory = Path(temporary_directory) / "asset"
        staged_directory.mkdir()
        staged_asset = staged_directory / destination.name
        if source.is_dir():
            shutil.copytree(
                source, staged_asset, symlinks=True, copy_function=shutil.copyfile
            )
            for directory in [staged_asset, *staged_asset.rglob("*")]:
                if not directory.is_symlink() and directory.is_dir():
                    directory.chmod(directory.stat().st_mode | stat.S_IWUSR)
        else:
            shutil.copyfile(source, staged_asset)

        try:
            staged_directory.rename(destination.parent)
        except OSError as error:
            if (
                error.errno not in (errno.EEXIST, errno.ENOTEMPTY)
                or not destination.exists()
            ):
                raise


if __name__ == "__main__":
    seed(*(Path(argument) for argument in sys.argv[1:]))
