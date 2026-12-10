"""Estimate one Civilization V unit-versus-unit combat exchange."""

import math
from collections import Counter, defaultdict
from dataclasses import dataclass
import re

@dataclass(frozen=True)
class CombatRules:
    max_hp: int
    wounded_penalty: int
    melee_damage: int
    ranged_damage: int

    @classmethod
    def from_mod(cls, mod):
        defines = {row.field("Name"): row.field("Value") for row in mod.rows("Defines")}

        return cls(int(defines["MAX_HIT_POINTS"]), int(defines["WOUNDED_DAMAGE_MULTIPLIER"]),
                   int(defines["ATTACK_SAME_STRENGTH_MIN_DAMAGE"]),
                   int(defines["RANGE_ATTACK_SAME_STRENGTH_MIN_DAMAGE"]))


@dataclass(frozen=True)
class DamageEstimate:
    mean: float
    minimum: int
    maximum: int
    lethal_chance: float


def damage_rolls(strength, opposing_strength, hp, rules, *, ranged=False):
    """Count outcomes following the Lekmod combat predictor's integer rounding."""
    ratio = min(10, max(strength, opposing_strength) / min(strength, opposing_strength))
    factor = (((ratio + 3) / 4) ** 4 + 1) / 2
    if strength < opposing_strength:
        factor = 1 / factor
    wounded_ratio = max(1, rules.max_hp - math.trunc((rules.max_hp - hp) * rules.wounded_penalty / 100))
    baseline = rules.ranged_damage if ranged else rules.melee_damage
    minimum = baseline * wounded_ratio // rules.max_hp
    # CvCombatInfo::doRandomness uses a fixed spread and scales the roll separately.
    return Counter(max(1, int((minimum + roll * wounded_ratio // 100) * factor) // 100)
                   for roll in range(1200))


def simulate(attacker_strength, defender_strength, attacker_hp, defender_hp, rules, *, ranged=False):
    """Return estimates for damage taken by the attacker and defender."""
    for strength in (attacker_strength, defender_strength):
        if not math.isfinite(strength) or not 0.01 <= strength <= 100_000:
            raise ValueError("Effective strengths must be between 0.01 and 100,000.")
    if not all(1 <= hp <= rules.max_hp for hp in (attacker_hp, defender_hp)):
        raise ValueError(f"Current HP must be between 1 and {rules.max_hp}.")

    outgoing = damage_rolls(attacker_strength, defender_strength, attacker_hp, rules, ranged=ranged)
    retaliation = (Counter({0: 1}) if ranged else
                   damage_rolls(defender_strength, attacker_strength, defender_hp, rules))
    attacker_losses, defender_losses = Counter(), Counter()
    for hit, hits in outgoing.items():
        for counter, counters in retaliation.items():
            dealt, taken = min(hit, defender_hp), min(counter, attacker_hp)
            if dealt == defender_hp and taken == attacker_hp:
                # The side with less total damage survives at 1 HP. Ties favor the defender.
                if hit - defender_hp > counter - attacker_hp:
                    taken -= 1
                else:
                    dealt -= 1
            attacker_losses[taken] += hits * counters
            defender_losses[dealt] += hits * counters

    def estimate(losses, hp):
        total = sum(losses.values())
        mean = sum(loss * count for loss, count in losses.items()) / total
        return DamageEstimate(mean, min(losses), max(losses), losses[hp] / total)

    return estimate(attacker_losses, attacker_hp), estimate(defender_losses, defender_hp)



@dataclass(frozen=True)
class CombatContext:
    era: str = ""
    terrain: str = ""
    feature: str = ""
    hills: bool = False
    river: bool = False
    fortify_turns: int = 0


@dataclass(frozen=True)
class Combatant:
    unit_type: str
    hp: int
    promotions: tuple[str, ...] = ()
    friendly_territory: bool = False
    extra_modifier: int = 0
    base_override: float | None = None
    flanking_units: int = 0


@dataclass(frozen=True)
class CombatStrength:
    base: float
    modifiers: tuple[tuple[str, int], ...]

    @property
    def effective(self):
        # The game floors the combined modifier at -90%.
        return self.base * max(10, 100 + sum(value for _, value in self.modifiers)) / 100


PROMOTION_LINKS = {
    "UnitPromotions_Domains": ("DomainType", "Domain"),
    "UnitPromotions_UnitClasses": ("UnitClassType", "Class"),
    "UnitPromotions_UnitCombatMods": ("UnitCombatType", "CombatClass"),
    "UnitPromotions_Terrains": ("TerrainType", None),
    "UnitPromotions_Features": ("FeatureType", None),
}


class CombatModel:
    """Load complete source rows and calculate a standard combat exchange."""

    def __init__(self, mod):
        self.mod = mod
        self.rules = CombatRules.from_mod(mod)
        self.defines = {row.field("Name"): int(row.field("Value"))
                        for row in mod.rows("Defines")
                        if row.field("Name") in {
                            "FORTIFY_MODIFIER_PER_TURN", "MAX_FORTIFY_TURNS",
                            "HILLS_EXTRA_DEFENSE", "FLAT_LAND_EXTRA_DEFENSE", "RIVER_ATTACK_MODIFIER",
                            "BONUS_PER_ADJACENT_FRIEND",
                        }}
        self.units = self.by_type("Units")
        self.promotions = self.by_type("UnitPromotions")
        self.terrains = self.by_type("Terrains")
        self.features = self.by_type("Features")
        self.eras = self.by_type("Eras")
        self.era_order = {key: self.number(row, "ID") for key, row in self.eras.items()}
        self.unit_links = defaultdict(list)
        self.promotion_links = defaultdict(list)
        for table in mod.table_names():
            if table.startswith("Unit_"):
                for row in mod.rows(table):
                    self.unit_links[row.field("UnitType")].append(row)
            elif table in PROMOTION_LINKS:
                for row in mod.rows(table):
                    self.promotion_links[row.field("PromotionType")].append(row)

    def by_type(self, table):
        return {row.field("Type"): row for row in self.mod.rows(table)}

    def number(self, row, field):
        return int(self.mod.field_with_default(row, field) or 0) if row else 0

    def flag(self, row, field):
        return bool(row and self.mod.field_with_default(row, field).lower() in {"1", "true"})

    def era_reached(self, era, required):
        return era in self.era_order and required in self.era_order and self.era_order[era] >= self.era_order[required]

    def starting_promotions(self, unit_type, era=""):
        return tuple(dict.fromkeys(
            row.field("PromotionType") for row in self.unit_links[unit_type]
            if row.table == "Unit_FreePromotions" or
            (row.table == "Unit_FreePromotionEras" and self.era_reached(era, row.field("EraType")))
        ))

    def unit_stat(self, unit_type, field, era=""):
        change_field = {"Combat": "StrengthChange", "RangedCombat": "RangedStrengthChange",
                        "Moves": "MovesChange"}[field]
        return self.number(self.units[unit_type], field) + sum(
            self.number(row, change_field) for row in self.unit_links[unit_type]
            if row.table == "Unit_EraStrengthChanges" and self.era_reached(era, row.field("EraType"))
        )

    def strength(self, side, enemy, context, *, attacking, ranged):
        unit = self.units.get(side.unit_type)
        opponent = self.units.get(enemy.unit_type)
        active = [self.promotions[key] for key in dict.fromkeys(side.promotions) if key in self.promotions]
        base = side.base_override
        if base is None:
            melee = self.unit_stat(side.unit_type, "Combat", context.era)
            shot = self.unit_stat(side.unit_type, "RangedCombat", context.era)
            if attacking and ranged:
                base = melee // 2 if any(self.flag(p, "RangedSupportFire") for p in active) else shot
            elif not attacking and ranged and shot > 0 and unit.field("Domain") != "DOMAIN_SEA":
                base = shot
            else:
                base = melee

        terrain, feature = self.terrains.get(context.terrain), self.features.get(context.feature)
        rough = context.hills or self.flag(feature, "Rough")
        plot_kind = "Rough" if rough else "Open"
        phase = "Attack" if attacking else "Defense"
        fields = ["CombatPercent", f"{phase}Mod"]
        if attacking and ranged:
            fields += ["RangedAttackModifier", f"{plot_kind}RangedAttackMod"]
        else:
            fields.append(f"{plot_kind}{phase}")
        if context.hills:
            fields.append(f"Hills{phase}")
        if attacking and context.fortify_turns:
            fields.append("AttackFortifiedMod")
        if attacking and enemy.hp < self.rules.max_hp:
            fields.append("AttackWoundedMod")
        if ranged and not attacking:
            fields.append("RangedDefenseMod")
        if side.friendly_territory:
            fields.append("FriendlyLandsModifier")
            if attacking:
                fields.append("FriendlyLandsAttackModifier")
        else:
            fields.append("OutsideFriendlyLandsModifier")

        modifiers = []
        for promotion in active:
            pieces = [(name, self.number(promotion, name)) for name in fields]
            for link in self.promotion_links[promotion.field("Type")]:
                target_column, opponent_column = PROMOTION_LINKS[link.table]
                if opponent_column:
                    target = opponent.field(opponent_column) if opponent else ""
                else:
                    target = context.feature if target_column == "FeatureType" else ""
                    if target_column == "TerrainType" and not feature:
                        target = context.terrain
                        if context.hills and link.field(target_column) == "TERRAIN_HILL":
                            target = "TERRAIN_HILL"
                if target and target == link.field(target_column):
                    value = self.number(link, "Modifier")
                    if link.table != "UnitPromotions_UnitCombatMods":
                        value += self.number(link, phase)
                    related = self.terrains.get(target) or self.features.get(target)
                    pieces.append((self.mod.display_name(related) if related else target, value))
            modifiers.extend((f"{self.mod.display_name(promotion)} · {name}", value)
                             for name, value in pieces if value)

        if side.flanking_units and not ranged:
            flank_modifier = max(0, sum(self.number(p, "FlankAttackModifier") for p in active))
            bonus = self.defines["BONUS_PER_ADJACENT_FRIEND"] * side.flanking_units
            modifiers.append(("Flanking", bonus * (100 + flank_modifier) // 100))

        if attacking and context.river and not ranged and not any(self.flag(p, "River") for p in active):
            modifiers.append(("River crossing", self.defines["RIVER_ATTACK_MODIFIER"]))
        if not attacking:
            no_terrain_bonus = any(self.flag(p, "NoDefensiveBonus") for p in active)
            if context.hills:
                label, amount = "Hills", self.defines["HILLS_EXTRA_DEFENSE"]
            elif feature:
                label, amount = self.mod.display_name(feature), self.number(feature, "Defense")
            else:
                label, amount = "Terrain", self.number(terrain, "Defense")
                if terrain and not self.flag(terrain, "Water"):
                    amount += self.defines["FLAT_LAND_EXTRA_DEFENSE"]
            if amount and (amount < 0 or not no_terrain_bonus):
                modifiers.append((label, amount))
            if context.fortify_turns and not (ranged and any(self.flag(p, "NoFortifyVsRanged") for p in active)):
                turns = min(context.fortify_turns, self.defines["MAX_FORTIFY_TURNS"])
                modifiers.append(("Fortification", turns * self.defines["FORTIFY_MODIFIER_PER_TURN"]))
        if side.extra_modifier:
            modifiers.append(("Manual adjustment", side.extra_modifier))
        return CombatStrength(base, tuple(modifiers))

    def resolve(self, attacker, defender, context, *, ranged=False):
        if not all(0 <= side.flanking_units <= 6 for side in (attacker, defender)):
            raise ValueError("Flanking units must be between 0 and 6 per side.")
        if context.fortify_turns < 0:
            raise ValueError("Fortify turns must be zero or more.")
        attack = self.strength(attacker, defender, context, attacking=True, ranged=ranged)
        defense = self.strength(defender, attacker, context, attacking=False, ranged=ranged)
        if ranged and attack.base <= 0:
            raise ValueError("Choose an attacker that can fire at range or enter a base override.")
        damage = simulate(attack.effective, defense.effective, attacker.hp, defender.hp, self.rules, ranged=ranged)
        return (attack, defense), damage


def live_prediction_command(attacker_player, attacker_unit, defender_player, defender_unit, *, ranged=False):
    """Build a FireTuner command for the running game's read-only DLL prediction."""
    identifiers = (attacker_player, attacker_unit, defender_player, defender_unit)
    if any(type(value) is not int or not 0 <= value <= 2_147_483_647 for value in identifiers):
        raise ValueError("Player and unit IDs must be nonnegative integers.")
    ranged_flag = "true" if ranged else "false"
    return (
        f"local ap,dp=Players[{attacker_player}],Players[{defender_player}]; "
        f"local a,d=ap and ap:GetUnitByID({attacker_unit}),dp and dp:GetUnitByID({defender_unit}); "
        "if not a or not d then print('LEKMOD_COMBAT_ERROR: unit not found') "
        "elseif a==d then print('LEKMOD_COMBAT_ERROR: choose two different units') "
        "elseif not Game.GetCombatDamage then print('LEKMOD_COMBAT_ERROR: DLL predictor unavailable') "
        f"else local p=Game.GetCombatDamage(a,nil,d,nil,nil,d:GetPlot(),{ranged_flag},false,false); "
        "print(string.format('LEKMOD_COMBAT %d %d %d %d',"
        "p.Defender.DamageInflicted,p.Attacker.DamageInflicted,"
        "p.Attacker.MaxHitPoints-p.Attacker.FinalDamage,p.Defender.MaxHitPoints-p.Defender.FinalDamage)); end"
    )


def parse_live_prediction(output):
    """Read the prediction marker from a pasted FireTuner console line."""
    result = re.search(r"\bLEKMOD_COMBAT\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s*$", output)
    if result:
        return tuple(map(int, result.groups()))
    error = re.search(r"\bLEKMOD_COMBAT_ERROR:\s*(.+)", output)
    if error:
        raise ValueError(error.group(1).strip())
    raise ValueError("Paste the LEKMOD_COMBAT result line from FireTuner.")
