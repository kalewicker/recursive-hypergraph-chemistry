"""Audit one registered M4.5 panel using only its saved CSV streams."""

import argparse
import csv
import hashlib
import json
from pathlib import Path


MASK = (1 << 64) - 1
SEEDS = range(201, 205)
RATES = (32, 64, 128)
ATTEMPTS_PER_EPOCH = 16_384


def splitmix(state):
    state = (state + 0x9E3779B97F4A7C15) & MASK
    value = state
    value = ((value ^ (value >> 30)) * 0xBF58476D1CE4E5B9) & MASK
    value = ((value ^ (value >> 27)) * 0x94D049BB133111EB) & MASK
    return state, value ^ (value >> 31)


def placements(seed):
    _, state = splitmix(seed ^ 0x534F5552)
    options = list(range(256))
    draws = []
    for _ in range(64):
        threshold = (1 << 64) % len(options)
        while True:
            state, draw = splitmix(state)
            if draw >= threshold:
                break
        draws.append(options.pop(draw % len(options)))
    stringify = lambda ids: "-".join(map(str, sorted(ids)))
    return stringify(draws), stringify(draws[:16])


def rows(path, names=()):
    with path.open(newline="") as stream:
        return [
            {key: value if key in names else int(value) for key, value in row.items()}
            for row in csv.DictReader(stream)
        ]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify_accounting(row, matter, tokens, opening, limit, previous):
    require(row["attempts"] == row["epoch"] * ATTEMPTS_PER_EPOCH, "Clock mismatch")
    mass = sum(row[key] for key in ("atoms", "edges", "shells", "bindings", "idle_m"))
    require(mass == matter, "Matter mismatch")
    require(row["active_u"] + row["spent_w"] == tokens, "Energy mismatch")
    require(row["burn"] == opening + row["recycled"] - row["active_u"], "Burn mismatch")
    require(0 <= row["recycled"] - previous.get("recycled", 0) <= limit, "Recycling bound")
    require(row["burn"] >= previous.get("burn", 0), "Burn declined")
    require(row["commits"] >= previous.get("commits", 0), "Commit count declined")


def verify_seeds(path):
    data = rows(path, ("sources", "seed_patches"))
    expected = [(rate, seed, epoch) for rate in RATES for seed in SEEDS for epoch in range(22)]
    actual = [(row["rate"], row["seed"], row["epoch"]) for row in data]
    require(actual == expected, "Seed panel roster incomplete or out of order")
    summaries = []
    for start in range(0, len(data), 22):
        cell = data[start : start + 22]
        initial, terminal = cell[0], cell[-1]
        source_list, seed_list = placements(initial["seed"])
        require(
            [initial[key] for key in ("atoms", "edges", "shells", "bindings", "idle_m", "active_u", "spent_w")]
            == [5504, 3312, 144, 288, 7136, 32768, 98304],
            "Wrong initial inventories",
        )
        require(
            [initial[key] for key in ("b1_alive", "b1_intact", "b1_decodable", "lean_alive", "lean_intact")]
            == [144, 144, 96, 32, 32],
            "Wrong initial cohort",
        )
        previous = {}
        for row in cell:
            require((row["sources"], row["seed_patches"]) == (source_list, seed_list), "Wrong placements")
            verify_accounting(row, 16384, 131072, 32768, 4 * 64 * row["rate"] if row["epoch"] else 0, previous)
            require(0 <= row["b1_intact"] <= row["b1_alive"] <= 144, "B1 count bounds")
            require(0 <= row["lean_intact"] <= row["lean_alive"] <= 32, "Lean count bounds")
            require(0 <= row["b1_decodable"] <= row["b1_alive"], "Decodable count bounds")
            require(row["shells"] == row["b1_alive"], "Unaccounted shell in fixed topology")
            require(
                0 <= row["no_energy"] + row["commits"] + row["invalid_carrier"] <= row["attempts"],
                "Attempt count bounds",
            )
            for key in ("b1_alive", "b1_intact", "lean_alive", "lean_intact"):
                require(row[key] <= previous.get(key, row[key]), "A fixed cohort unexpectedly recovered")
            previous = row
        summaries.append({
            **{key: terminal[key] for key in (
                "rate", "seed", "b1_alive", "b1_intact", "b1_decodable", "lean_alive", "lean_intact",
                "active_u", "recycled", "burn", "commits", "no_energy"
            )},
            "first_lean_loss": next((row["epoch"] for row in cell if row["lean_intact"] < 32), None),
        })
    return summaries


def verify_fossils(path):
    data = rows(path, ("fixture",))
    require(
        [(row["fixture"], row["epoch"]) for row in data]
        == [(fixture, epoch) for fixture in ("open40", "sealed10") for epoch in range(9)],
        "Fossil roster incomplete or out of order",
    )
    open40, sealed10 = data[:9], data[9:]
    for cell, atoms, edges, pores in [(open40, 41, 40, 2), (sealed10, 11, 10, 0)]:
        previous = {}
        initial = cell[0]
        require(
            [initial[key] for key in ("atoms", "inside_edges", "inward_pores", "inside_u", "root_u")]
            == [atoms, edges, pores, 0, 128],
            "Wrong fossil starting conditions",
        )
        for row in cell:
            verify_accounting(row, 120, 512, 128, 256 if row["epoch"] else 0, previous)
            require(row["commits"] == 0 and row["atoms"] == atoms, "Fossil activity or descendant loss")
            require(row["active_u"] == row["root_u"] + row["inside_u"], "Fossil pool mismatch")
            require(row["alive"] == row["shells"] and row["inward_pores"] == row["bindings"], "Fossil inventory mismatch")
            require(row["inside_edges"] <= previous.get("inside_edges", edges), "Fossil gained an edge")
            previous = row

    opening_inflow = 128 + open40[1]["recycled"] - open40[1]["root_u"]
    return {
        "open_gate": 0 < opening_inflow <= 32 and open40[1]["alive"] == 1 and open40[1]["misses"] > 0,
        "open_epoch1_inflow": opening_inflow,
        "open_epoch1_misses": open40[1]["misses"],
        "open_epoch8_alive": open40[-1]["alive"],
        "open_epoch8_edges": open40[-1]["inside_edges"],
        "sealed_gate": [row["alive"] for row in sealed10] == [1] * 4 + [0] * 5,
        "sealed_dissolution": next((row["epoch"] for row in sealed10 if row["alive"] == 0), None),
    }


def verify_decoder(path):
    panel = rows(path, ("operator",))
    require([row["operator"] for row in panel] == ["s7-mutate", "s8-splice"], "Wrong F23 operators")
    for row in panel:
        require(row["assigned"] == 192, "Wrong F23 denominator")
        require(
            0 <= row["strict"] <= row["forgiving"] <= row["changed"] <= row["committed"] <= 192,
            "Inconsistent decoder counts",
        )
    strict = sum(row["strict"] for row in panel)
    forgiving = sum(row["forgiving"] for row in panel)
    changed = sum(row["changed"] for row in panel)
    gate = all(row["changed"] > 0 and row["strict"] > 0 and row["forgiving"] > 0 for row in panel)
    return {
        "gate": gate,
        "changed": changed,
        "strict": strict,
        "forgiving": forgiving,
        "threshold_choice": ("forgiving" if strict * 50 < changed else "strict") if gate else None,
    }


def verify(directory):
    inputs = [directory / name for name in ("seeds.csv", "fossils.csv", "f23.csv")]
    seeds, fossils, decoder = verify_seeds(inputs[0]), verify_fossils(inputs[1]), verify_decoder(inputs[2])
    default = [result for result in seeds if result["rate"] == 64]
    default_gate = all(result["first_lean_loss"] is None for result in default)
    freeze = default_gate and fossils["open_gate"] and fossils["sealed_gate"] and decoder["gate"]
    return {
        "checks": {
            "complete": True,
            "default_seed_gate": default_gate,
            "freeze_cost_table": freeze,
            "frozen_decoder": decoder["threshold_choice"] if freeze else None,
        },
        "seeds": seeds,
        "fossils": fossils,
        "decoder": decoder,
        "sha256": {path.name: hashlib.sha256(path.read_bytes()).hexdigest() for path in inputs},
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    print(json.dumps(verify(parser.parse_args().directory), indent=2))
