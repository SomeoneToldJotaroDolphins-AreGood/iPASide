"""Tests for Linux-specific engine support (XDG paths, usbmuxd status, Avahi, lockdown dir)."""

from __future__ import annotations

import os
import sys
from pathlib import Path

import pytest

from ipaside_engine import apple_support, doctor, pairing, paths


def test_data_dir_respects_xdg_data_home_on_linux(tmp_path, monkeypatch):
    if os.name == "nt":
        pytest.skip("POSIX XDG test")
    monkeypatch.delenv("LOCALAPPDATA", raising=False)
    monkeypatch.setenv("XDG_DATA_HOME", str(tmp_path))
    assert paths.data_dir() == tmp_path / "iPASide"


def test_default_lockdown_dir_matches_platform(monkeypatch):
    monkeypatch.setattr(pairing.os, "name", "posix")
    monkeypatch.setattr(pairing.sys, "platform", "linux")
    assert pairing.default_lockdown_dir() == Path("/var/lib/lockdown")

    monkeypatch.setattr(pairing.sys, "platform", "darwin")
    assert pairing.default_lockdown_dir() == Path("/var/db/lockdown")


def test_linux_usbmuxd_running_when_socket_reachable(monkeypatch):
    monkeypatch.setattr(apple_support, "_host_os", lambda: "posix")
    monkeypatch.setattr(apple_support, "_is_linux", lambda: True)
    monkeypatch.setattr(apple_support, "_usbmuxd_socket_reachable", lambda: True)

    state = apple_support.status()
    assert state["state"] == apple_support.RUNNING
    assert state["service_name"] == "usbmuxd"
    assert state["service_state"] == "RUNNING"


def test_linux_usbmuxd_on_demand_counts_as_running(monkeypatch):
    monkeypatch.setattr(apple_support, "_host_os", lambda: "posix")
    monkeypatch.setattr(apple_support, "_is_linux", lambda: True)
    monkeypatch.setattr(apple_support, "_usbmuxd_socket_reachable", lambda: False)
    monkeypatch.setattr(apple_support, "_usbmuxd_binary", lambda: "/usr/sbin/usbmuxd")
    monkeypatch.setattr(apple_support, "_usbmuxd_on_demand_available", lambda: True)

    state = apple_support.status()
    assert state["state"] == apple_support.RUNNING
    assert state["service_state"] == "ON_DEMAND"


def test_linux_usbmuxd_stopped_when_installed_without_udev_or_socket(monkeypatch):
    monkeypatch.setattr(apple_support, "_host_os", lambda: "posix")
    monkeypatch.setattr(apple_support, "_is_linux", lambda: True)
    monkeypatch.setattr(apple_support, "_usbmuxd_socket_reachable", lambda: False)
    monkeypatch.setattr(apple_support, "_usbmuxd_binary", lambda: "/usr/sbin/usbmuxd")
    monkeypatch.setattr(apple_support, "_usbmuxd_on_demand_available", lambda: False)

    state = apple_support.status()
    assert state["state"] == apple_support.STOPPED
    assert "usbmuxd" in state["detail"]


def test_linux_usbmuxd_missing_when_binary_absent(monkeypatch):
    monkeypatch.setattr(apple_support, "_host_os", lambda: "posix")
    monkeypatch.setattr(apple_support, "_is_linux", lambda: True)
    monkeypatch.setattr(apple_support, "_usbmuxd_socket_reachable", lambda: False)
    monkeypatch.setattr(apple_support, "_usbmuxd_binary", lambda: None)

    state = apple_support.status()
    assert state["state"] == apple_support.MISSING
    assert "usbmuxd" in state["detail"]


def test_linux_doctor_names_usbmuxd(monkeypatch):
    if not sys.platform.startswith("linux"):
        pytest.skip("Linux-only doctor label")
    monkeypatch.setattr(apple_support, "_host_os", lambda: "posix")
    monkeypatch.setattr(apple_support, "_is_linux", lambda: True)
    monkeypatch.setattr(apple_support, "_usbmuxd_socket_reachable", lambda: True)

    check = doctor._check_amds()
    assert check["name"] == "USB device daemon (usbmuxd)"
    assert check["status"] == doctor.OK
