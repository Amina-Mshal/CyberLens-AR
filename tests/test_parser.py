from services.parser import parse_label


def test_full_label():
    r = parse_label("AcmeNet\nModel: AX-3000\nHW Ver: 1.2\nFW: 1.3.0\nS/N: ACX30001234567\nMAC: 00:1A:2B:3C:4D:5E")
    assert (r["manufacturer"], r["model"], r["hardware_version"], r["firmware_version"]) == ("AcmeNet", "AX-3000", "1.2", "1.3.0")
    assert r["serial_detected"] is True
    assert "ACX30001234567" not in str(r) and "00:1A" not in str(r)


def test_model_no_and_hardware_version_words():
    r = parse_label("Contoso Networks\nModel No.: CS-2408\nHardware Version: 2.0\nFirmware Version: 3.1.0")
    assert r["model"] == "CS-2408" and r["hardware_version"] == "2.0" and r["firmware_version"] == "3.1.0"


def test_firmware_not_mistaken_for_hardware():
    r = parse_label("Globex\nModel: GX-100\nFW Ver: 2.0.1")
    assert r["hardware_version"] is None and r["firmware_version"] == "2.0.1"


def test_tplink_ver_line():
    r = parse_label("TP-Link\nModel: Archer C7\nVer: 5.0")
    assert r["manufacturer"] == "TP-Link" and r["model"] == "Archer C7" and r["hardware_version"] == "5.0"


def test_guessed_model_is_flagged_low_confidence():
    r = parse_label("Cisco\nSomething WS-C2960 blah")
    assert r["confidence"]["model"] < 0.5
    assert any("guessed" in w for w in r["warnings"])


def test_unknown_everything():
    r = parse_label("hello world")
    assert r["manufacturer"] is None and r["model"] is None and len(r["warnings"]) >= 2
