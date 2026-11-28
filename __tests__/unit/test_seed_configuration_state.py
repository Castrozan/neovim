import subprocess
import sys

import pytest


@pytest.fixture
def seed_configuration_state(repository_root, tmp_path):
    state_directory = tmp_path / "state"

    def seed(pinned_asset, previous_asset, version):
        destination = state_directory / version / pinned_asset.name
        subprocess.run(
            [
                sys.executable,
                repository_root / "scripts/seed-configuration-state.py",
                state_directory,
                pinned_asset,
                previous_asset,
                destination,
            ],
            check=True,
        )
        return destination

    return seed


def test_first_activation_keeps_existing_editor_settings(
    seed_configuration_state, tmp_path
):
    pinned_asset = tmp_path / "lazyvim.json"
    pinned_asset.write_text("pinned settings")
    previous_asset = tmp_path / "previous-settings"
    previous_asset.write_text("user settings")

    installed_asset = seed_configuration_state(pinned_asset, previous_asset, "first")
    assert installed_asset.read_text() == "user settings"

    installed_asset.write_text("new user settings")
    assert (
        seed_configuration_state(pinned_asset, previous_asset, "first").read_text()
        == "new user settings"
    )

    updated_asset = seed_configuration_state(pinned_asset, installed_asset, "second")
    assert updated_asset.read_text() == "pinned settings"
    assert installed_asset.read_text() == "new user settings"


def test_spell_seed_is_writable_with_a_read_only_source(
    seed_configuration_state, tmp_path
):
    pinned_asset = tmp_path / "spell"
    pinned_asset.mkdir()
    dictionary = pinned_asset / "en.utf-8.add"
    dictionary.write_text("pinnedword\n")
    dictionary.chmod(0o444)
    pinned_asset.chmod(0o555)

    installed_asset = seed_configuration_state(
        pinned_asset, tmp_path / "absent", "first"
    )
    installed_dictionary = installed_asset / dictionary.name
    assert installed_dictionary.read_text() == "pinnedword\n"
    installed_dictionary.write_text("pinnedword\nnewword\n")
    (installed_asset / "en.utf-8.add.spl").touch()
    assert dictionary.read_text() == "pinnedword\n"
