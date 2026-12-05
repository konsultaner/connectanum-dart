"""Private fixed-source N2 comparison; retain every original A/B/B/A outcome."""
import argparse
import datetime
import hashlib
import json
import os
import platform
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(os.environ["GITHUB_WORKSPACE"])
OUT = ROOT / "out/gateway-owned-cbor-flat-abba"
BASELINE = "05aac1667b988cd4ca1c80db16cb10b609f1bd18"
CANDIDATE = "2311e859b9d89305073c971b391dd3626aa0dd98"
N2 = "03a218dc0d9f90ee217690880d00cdb172a76718f0b3cdc92ffeee6622601e3f"
NATIVE = "fd93136647bfd107a1dd3f02efce9f52eb58437741d935aa42375cb0a87bd407"
LOCKS = {
    "pubspec.lock": "a4c83bb8a2fc13ab0310c00408aa34b8435ed71abd20e755a1b09decdd441b35",
    "native/transport/Cargo.lock": "5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541",
}
PROBE_FILES = {
    ".github/scripts/gateway_owned_cbor_flat_abba.py",
    ".github/workflows/gateway-owned-cbor-flat-abba.yml",
}
CHANGES = {
    "packages/connectanum_core/lib/src/mqtt/packet_codec.dart",
    "packages/connectanum_core/lib/src/serializer/cbor/serializer.dart",
    "packages/connectanum_core/test/mqtt/mqtt_publish_storage_test.dart",
    "packages/connectanum_core/test/serializer/cbor/flat_binary_arguments_test.dart",
    "packages/connectanum_router/lib/src/mqtt/qos0_broker.dart",
    "packages/connectanum_router/lib/src/native/mqtt_frame_buffer.dart",
    "packages/connectanum_router/lib/src/native/runtime.dart",
    "packages/connectanum_router/lib/src/router/owned_cbor_value.dart",
    "packages/connectanum_router/lib/src/router/router_instance.dart",
    "packages/connectanum_router/lib/src/router/router_instance/router_binding.dart",
    "packages/connectanum_router/lib/src/router/router_instance/router_boss.dart",
    "packages/connectanum_router/lib/src/router/router_instance/router_internal_session.dart",
    "packages/connectanum_router/test/mqtt/mqtt_gateway_broker_test.dart",
    "packages/connectanum_router/test/mqtt/mqtt_native_router_integration_test.dart",
    "packages/connectanum_router/test/mqtt/mqtt_wamp_gateway_integration_test.dart",
    "packages/connectanum_router/test/native/mqtt_frame_buffer_test.dart",
    "packages/connectanum_router/test/owned_cbor_value_test.dart",
    "packages/connectanum_router/test/support/mqtt_frame_gc_probe.dart",
}

sys.path.insert(0, str(ROOT / "tool"))
import run_mqtt_gateway_benchmark as gate


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def save(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=2) + "\n")


def snapshot():
    names = subprocess.check_output(
        ["git", "ls-files", "-z"], cwd=ROOT
    ).decode().split("\0")
    return {name: sha(ROOT / name) for name in sorted(names) if name}


def admit():
    OUT.mkdir(parents=True, exist_ok=False)
    assert not git("status", "--porcelain")
    probe = git("rev-parse", "HEAD")
    subprocess.run(
        ["git", "merge-base", "--is-ancestor", CANDIDATE, probe], cwd=ROOT, check=True
    )
    assert set(git("diff", "--name-only", CANDIDATE, probe).splitlines()) == PROBE_FILES
    assert set(git("diff", "--name-only", BASELINE, CANDIDATE).splitlines()) == CHANGES
    for path, digest in LOCKS.items():
        assert sha(ROOT / path) == digest
    cpu = Path("/proc/cpuinfo").read_text()
    signature = gate.cpu_signature_sha256(cpu)
    eligible = platform.machine() == "aarch64" and os.cpu_count() == 4 and signature == N2
    (OUT / "cpuinfo.txt").write_text(cpu)
    record = {
        "probeCommit": probe,
        "baselineSource": BASELINE,
        "candidateSource": CANDIDATE,
        "architecture": platform.machine(),
        "logicalCpus": os.cpu_count(),
        "cpuSignature": signature,
        "requiredOriginalN2Signature": N2,
        "eligible": eligible,
        "numericSelectionUsed": False,
        "candidateChanges": sorted(CHANGES),
        "probeOnlyChanges": sorted(PROBE_FILES),
        "driverSha256": sha(ROOT / ".github/scripts/gateway_owned_cbor_flat_abba.py"),
        "benchmarkToolSha256": sha(ROOT / "tool/run_mqtt_gateway_benchmark.py"),
        "budgetSha256": sha(ROOT / "tool/mqtt_gateway_arm64_benchmark_budgets.json"),
    }
    save(OUT / "admission.json", record)
    with open(os.environ["GITHUB_OUTPUT"], "a") as stream:
        stream.write(f"eligible={str(eligible).lower()}\n")
    print(json.dumps(record), flush=True)


def audit(directory, source, shard):
    phase = directory / "baseline"
    s = json.loads((phase / "summary.json").read_text())
    env = json.loads((phase / "environment.json").read_text())
    assert {key: s[key] for key in env} == env
    profiles = gate.shard_profiles(gate.profiles("release"), f"{shard}/16")
    assert len(profiles) == 2 and s["profiles"] == profiles
    assert s["overload_profiles"] == [] and s["overload"] == []
    assert s["source_commit"] == source and s["source_dirty"] is False
    assert s["diagnostic_only"] is False
    assert s["native_library_sha256"] == NATIVE
    assert s["worker_build"] == "dart_build_cli_current_source"
    assert s["cpu_signature_sha256"] == N2
    assert s["architecture"] == "aarch64" and s["logical_cpus"] == 4
    assert "3.14.0" in s["dart_version"]
    assert s["workload"] == dict(
        matrix="release", shard=f"{shard}/16", runs=5, messages=5000,
        warmup=200, warmup_seconds=1, drain_seconds=.5,
        load_timeout_seconds=300, overload_runs=3, overload_messages=2048,
        overload_stall_ms=20000,
    )
    budget = json.loads((ROOT / "tool/mqtt_gateway_arm64_benchmark_budgets.json").read_text())
    gate.check_hardware(budget, s, profiles)
    assert s["normal_vm_options"] is None
    assert s["retention_vm_options"] == gate.RETENTION_VM_OPTIONS
    assert s["retention_protocol"] == gate.RETENTION_PROTOCOL
    assert s["retention_timing"] == "stress_only_not_performance"
    assert s["native_outbound_queue_frames"] == 64
    assert s["paho_payload_oracle"] == "periodic_bytes_c_comparison"
    assert s["paho_tcp_nodelay"] and s["observe_publisher_disconnects"]
    assert s["quiescence_before_disconnect"]
    control = json.loads((phase / "retention-self-test.json").read_text())
    assert control["kind"] == "retention-self-test"
    assert control["protocol"] == gate.RETENTION_PROTOCOL
    assert control["collections"] == 12 and control["live_and_released_witnesses_verified"]
    assert control["rooted_witness_bytes"] == control["native_witness_bytes"] == 32 * 1048576
    assert control["rooted_witness_rss_growth_bytes"] >= 24 * 1048576
    assert control["native_witness_rss_growth_bytes"] >= 24 * 1048576
    assert control["native_witness_rss_drop_bytes"] >= 24 * 1048576
    assert control["max_young_capacity_bytes"] <= 16 * 1048576
    normal, retention, hashes = [], [], {}
    for prefix, paths, destination in [
        ("", gate.ALL_PATHS, normal),
        ("retention", gate.DIRECTIONS, retention),
    ]:
        for profile in profiles:
            for path in paths:
                file = phase / prefix / profile["id"] / path / "raw.jsonl"
                hashes[str(file.relative_to(phase))] = sha(file)
                rows = [json.loads(line) for line in file.read_text().splitlines() if line]
                assert len(rows) == 5 and {row["run"] for row in rows} == set(range(1, 6))
                publications = 0
                for row in rows:
                    assert row["profile"] == profile["id"] and row["path"] == path
                    assert row["duplicates"] == row["drops"] == row["errors"] == 0
                    assert row["sent"] == 5000 and row["received"] == 5000 * profile["subscribers"]
                    assert row["subscribers"] == profile["subscribers"]
                    assert row["load_disconnects"] == 0
                    gate.check_drained_queues(row["queues"], path)
                    for process in row["processes"].values():
                        gate.check_memory(process)
                    gate.check_warmup(row, 5000 if prefix else 200, 1)
                    publications += 5000 + row["warmup_messages"]
                    if path in gate.DIRECTIONS:
                        gate.check_publications(row["queues"], path, publications)
                    destination.append(row)
    assert len(normal) == 60 and len(retention) == 20
    actual = gate.summarize(normal, profiles, 5, budget, retention_rows=retention)
    assert actual == s["results"] and len(actual) == 4
    failures = [
        {"profile": row["profile"], "direction": row["direction"],
         "checks": [name for name, passed in row["checks"].items() if not passed]}
        for row in actual if not row["passed"]
    ]
    return {
        "source": source, "shard": shard, "normalRows": len(normal),
        "retentionRows": len(retention), "results": len(actual),
        "numericChecks": sum(len(row["checks"]) for row in actual),
        "summaryRecomputedExactly": True, "rawSha256": hashes,
        "summarySha256": sha(phase / "summary.json"),
        "workerSha256": s["worker_sha256"],
        "retentionWorkerSha256": s["retention_worker_sha256"],
        "failures": failures, "allNumericRulesPassed": not failures,
    }


def campaign():
    admission = json.loads((OUT / "admission.json").read_text())
    assert admission["eligible"] and admission["numericSelectionUsed"] is False
    assert git("rev-parse", "HEAD") == admission["probeCommit"]
    mosquitto = shutil.which("mosquitto")
    assert mosquitto is not None, "The pinned Mosquitto participant is unavailable"
    native_dir = OUT / "native"
    manifest = json.loads((native_dir / "manifest.json").read_text())
    assert manifest["librarySha256"] == NATIVE
    assert sha(native_dir / "libct_ffi.so") == NATIVE
    assert manifest["cargoLockSha256"] == LOCKS["native/transport/Cargo.lock"]
    assert len(manifest["sourceHashes"]) == 967
    receipt = {
        "admission": admission,
        "actualNativeBuildCommit": manifest["commit"],
        "nativeLibrarySha256": NATIVE,
        "mosquittoPath": mosquitto,
        "order": ["A0", "B1", "B2", "A3"],
        "rounds": [], "complete": False, "candidateQualified": False,
        "baselineNumericalFailuresAreRetained": True,
    }
    try:
        for label, source in [
            ("A0", BASELINE), ("B1", CANDIDATE),
            ("B2", CANDIDATE), ("A3", BASELINE),
        ]:
            subprocess.run(["git", "checkout", "--detach", source], cwd=ROOT, check=True)
            assert git("rev-parse", "HEAD") == source and not git("status", "--porcelain")
            for name, digest in manifest["sourceHashes"].items():
                assert sha(ROOT / name) == digest, name
            assert sha(ROOT / "tool/run_mqtt_gateway_benchmark.py") == admission["benchmarkToolSha256"]
            assert sha(ROOT / "tool/mqtt_gateway_arm64_benchmark_budgets.json") == admission["budgetSha256"]
            subprocess.run(["bin/bootstrap"], cwd=ROOT, check=True)
            for name, digest in LOCKS.items():
                assert sha(ROOT / name) == digest, name
            assert not git("status", "--porcelain")
            before = snapshot()
            round_dir = OUT / "rounds" / label
            round_dir.mkdir(parents=True, exist_ok=False)
            record = {
                "label": label, "actualSource": source,
                "startedAtUtc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
                "inputHashes": before, "cleanBefore": True, "shards": [],
                "complete": False,
            }
            receipt["rounds"].append(record)
            save(OUT / "receipt.json", receipt)
            for shard in [7, 11]:
                directory = round_dir / f"shard-{shard}"
                command = [
                    sys.executable, "tool/run_mqtt_gateway_benchmark.py",
                    "--output", str(directory / "baseline"),
                    "--matrix", "release", "--shard", f"{shard}/16",
                    "--budget", "tool/mqtt_gateway_arm64_benchmark_budgets.json",
                    "--paho-python", sys.executable, "--mosquitto", mosquitto,
                ]
                directory.mkdir()
                with (directory / "command.log").open("w") as stream:
                    result = subprocess.run(
                        command, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                        timeout=90 * 60,
                    )
                if not (directory / "baseline/summary.json").is_file():
                    record["shards"].append({
                        "shard": shard, "command": command,
                        "exitCode": result.returncode, "complete": False,
                        "commandLogSha256": sha(directory / "command.log"),
                    })
                    raise RuntimeError(
                        f"Shard {shard} exited {result.returncode} before a complete summary; "
                        "the original command log is retained"
                    )
                audited = audit(directory, source, shard)
                audited.update(command=command, exitCode=result.returncode)
                assert result.returncode == (0 if audited["allNumericRulesPassed"] else 1)
                record["shards"].append(audited)
                save(OUT / "receipt.json", receipt)
            after = snapshot()
            record.update(
                sourceFrozen=before == after,
                headUnchanged=git("rev-parse", "HEAD") == source,
                cleanAfter=not git("status", "--porcelain"),
                nativeLibraryUnchanged=sha(native_dir / "libct_ffi.so") == NATIVE,
                completedAtUtc=datetime.datetime.now(datetime.timezone.utc).isoformat(),
            )
            assert record["sourceFrozen"] and record["headUnchanged"] and record["cleanAfter"]
            assert record["nativeLibraryUnchanged"]
            record["complete"] = True
            record["allNumericRulesPassed"] = all(
                shard["allNumericRulesPassed"] for shard in record["shards"]
            )
            save(OUT / "receipt.json", receipt)
        receipt["complete"] = len(receipt["rounds"]) == 4
        receipt["candidateQualified"] = receipt["complete"] and all(
            record["allNumericRulesPassed"]
            for record in receipt["rounds"] if record["label"] in ["B1", "B2"]
        )
    except BaseException as error:
        receipt["executionError"] = f"{type(error).__name__}: {error}"
        raise
    finally:
        save(OUT / "receipt.json", receipt)
    print(json.dumps({
        "complete": receipt["complete"],
        "candidateQualified": receipt["candidateQualified"],
        "roundResults": {
            record["label"]: record.get("allNumericRulesPassed")
            for record in receipt["rounds"]
        },
    }), flush=True)
    assert receipt["candidateQualified"], "Candidate does not pass every original B-round rule"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--admit-only", action="store_true")
    if parser.parse_args().admit_only:
        admit()
    else:
        campaign()
