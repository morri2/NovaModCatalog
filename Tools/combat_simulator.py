"""Compare NovaMod units in a standalone Tkinter combat simulator."""

import tkinter as tk
from tkinter import messagebox, ttk
from tkinter.scrolledtext import ScrolledText
from xml.etree.ElementTree import ParseError

from mod_util.combat import Combatant, CombatContext, CombatModel, live_prediction_command, parse_live_prediction
from mod_util.editor_fields import text_for_tk
from mod_util.mod_art import IconAssets
from mod_util.mod_xml import ModXml
from mod_util.tk_portraits import Portraits


def choices(mod, rows, empty):
    return {empty: "", **{
        f"{mod.display_name(row)} ({key})": key
        for key, row in sorted(rows.items(), key=lambda item: mod.display_name(item[1]).casefold())
    }}


class UnitCard(ttk.LabelFrame):
    def __init__(self, parent, role, model, portraits, unit_choices, promotion_choices, changed):
        super().__init__(parent, text=role, padding=10)
        self.model, self.portraits, self.changed = model, portraits, changed
        self.unit_choices, self.promotion_choices = unit_choices, promotion_choices
        self.extra_promotions, self.excluded_promotions = set(), set()
        self.columnconfigure(0, weight=1)
        self.unit = ttk.Combobox(self, values=tuple(unit_choices), state="readonly", width=39)
        self.unit.grid(row=0, column=0, sticky="ew")
        self.unit.bind("<<ComboboxSelected>>", self.unit_changed)
        self.unit.current(0)

        identity = ttk.Frame(self)
        identity.grid(row=1, column=0, sticky="ew", pady=(8, 4))
        self.icon = ttk.Label(identity)
        self.icon.pack(side="left", padx=(0, 9))
        labels = ttk.Frame(identity)
        labels.pack(side="left", fill="x", expand=True)
        self.name = ttk.Label(labels, font="TkHeadingFont")
        self.name.pack(anchor="w")
        self.kind = ttk.Label(labels)
        self.kind.pack(anchor="w")
        self.details_button = ttk.Button(identity, text="Unit details…", command=self.show_details)
        self.details_button.pack(side="right")

        self.summary = ttk.Label(self, wraplength=420, justify="left")
        self.summary.grid(row=2, column=0, sticky="w")
        inputs = ttk.Frame(self)
        inputs.grid(row=3, column=0, sticky="ew", pady=6)
        self.hp = tk.StringVar(value=str(model.rules.max_hp))
        self.base = tk.StringVar()
        self.modifier = tk.StringVar(value="0")
        for index, (text, variable, width) in enumerate((
            ("Current HP", self.hp, 5), ("Base override", self.base, 8), ("Extra %", self.modifier, 6),
        )):
            ttk.Label(inputs, text=text).grid(row=0, column=index * 2, padx=(0, 3))
            ttk.Entry(inputs, textvariable=variable, width=width).grid(row=0, column=index * 2 + 1, padx=(0, 10))
        self.friendly = tk.BooleanVar()
        ttk.Checkbutton(inputs, text="Friendly territory", variable=self.friendly,
                        command=changed).grid(row=1, column=0, columnspan=2, sticky="w", pady=(4, 0))
        self.flanking = tk.StringVar(value="0")
        ttk.Label(inputs, text="Flanking units").grid(row=1, column=2, sticky="w")
        ttk.Spinbox(inputs, from_=0, to=6, width=4, textvariable=self.flanking,
                    command=changed).grid(row=1, column=3, sticky="w")

        promotion_controls = ttk.Frame(self)
        promotion_controls.grid(row=4, column=0, sticky="ew", pady=(2, 4))
        ttk.Label(promotion_controls, text="Active promotions").pack(side="left")
        ttk.Button(promotion_controls, text="Remove selected", command=self.remove_promotion).pack(side="right")
        promotion_list = ttk.Frame(self)
        promotion_list.grid(row=5, column=0, sticky="ew")
        self.promotions = tk.Listbox(promotion_list, height=4, exportselection=False)
        scrollbar = ttk.Scrollbar(promotion_list, command=self.promotions.yview)
        self.promotions.configure(yscrollcommand=scrollbar.set)
        self.promotions.pack(side="left", fill="x", expand=True)
        scrollbar.pack(side="right", fill="y")
        additions = ttk.Frame(self)
        additions.grid(row=6, column=0, sticky="ew", pady=(4, 0))
        self.promotion = ttk.Combobox(additions, values=tuple(promotion_choices), state="readonly", width=27)
        self.promotion.pack(side="left", fill="x", expand=True)
        ttk.Button(additions, text="Add promotion", command=self.add_promotion).pack(side="right", padx=(5, 0))
        self.active = ()

    @property
    def unit_type(self):
        return self.unit_choices[self.unit.get()]

    def unit_changed(self, _event=None):
        self.extra_promotions.clear()
        self.excluded_promotions.clear()
        self.base.set("" if self.unit_type else "10")
        self.changed()

    def refresh(self, era):
        model = self.model
        unit = model.units.get(self.unit_type)
        self.details_button.state(["!disabled" if unit else "disabled"])
        self.photo = (self.portraits.cached_for_row(unit, 64, sizes=(45, 80, 128, 256, 32), use_defaults=True)
                      if unit else None)
        self.icon.configure(image=self.photo or "")
        if unit:
            self.name.configure(text=model.mod.display_name(unit))
            self.kind.configure(text=f"{unit.field('Type')}  ·  {unit.field('Domain').removeprefix('DOMAIN_').title()}")
            melee, ranged, moves = (model.unit_stat(self.unit_type, stat, era)
                                    for stat in ("Combat", "RangedCombat", "Moves"))
            resources = [
                f"{model.number(link, 'Cost')} {link.field('ResourceType').removeprefix('RESOURCE_').title()}"
                for link in model.unit_links[self.unit_type] if link.table == "Unit_ResourceQuantityRequirements"
            ]
            self.summary.configure(text=(
                f"Combat {melee}   ·   Ranged {ranged}   ·   Range {model.number(unit, 'Range')}   ·   Moves {moves}\n"
                f"Production cost {model.number(unit, 'Cost')}"
                + (f"   ·   {', '.join(resources)}" if resources else "")
            ))
        else:
            self.name.configure(text="Custom unit")
            self.kind.configure(text="")
            self.summary.configure(text="Enter a base strength and any promotions you want to test.")

        starting = set(model.starting_promotions(self.unit_type, era))
        active = (starting | self.extra_promotions) - self.excluded_promotions
        ordered = tuple(sorted(active, key=lambda key: (self.promotion_name(key).casefold(), key)))
        if ordered != self.active:
            self.active = ordered
            self.promotions.delete(0, "end")
            for key in ordered:
                self.promotions.insert("end", self.promotion_name(key))

    def promotion_name(self, key):
        row = self.model.promotions.get(key)
        return self.model.mod.display_name(row) if row else key

    def add_promotion(self):
        key = self.promotion_choices.get(self.promotion.get())
        if key:
            self.extra_promotions.add(key)
            self.excluded_promotions.discard(key)
            self.changed()

    def remove_promotion(self):
        selection = self.promotions.curselection()
        if selection:
            key = self.active[selection[0]]
            self.extra_promotions.discard(key)
            self.excluded_promotions.add(key)
            self.changed()

    def combatant(self):
        base = self.base.get().strip()
        if not self.unit_type and not base:
            raise ValueError(f"Enter a base strength for the {self.cget('text').lower()}.")
        return Combatant(self.unit_type, int(self.hp.get()), self.active, self.friendly.get(),
                         int(self.modifier.get() or "0"), float(base) if base else None,
                         int(self.flanking.get()))

    def show_details(self):
        unit = self.model.units[self.unit_type]
        mod = self.model.mod
        dialog = tk.Toplevel(self)
        dialog.title(mod.display_name(unit))
        panel = ScrolledText(dialog, wrap="word", width=78, height=25)
        panel.pack(fill="both", expand=True, padx=8, pady=8)
        help_text = mod.resolve_hover_description(unit)
        if help_text:
            panel.insert("end", text_for_tk(help_text) + "\n\n")
        for field in mod.column_definitions("Units"):
            value = mod.field_with_default(unit, field)
            if value:
                panel.insert("end", f"{field}: {mod.resolve_textcode(value) or value}\n")
        for row in self.model.unit_links[self.unit_type]:
            text = ", ".join(f"{key}={value}" for key, value in mod.non_default_fields(row) if key != "UnitType")
            panel.insert("end", f"\n{row.table}: {text}")
        panel.configure(state="disabled")


class CombatSimulator:
    def __init__(self, window, model, assets):
        self.window, self.model = window, model
        mod = model.mod
        self.portraits = Portraits(window, mod, assets)
        window.title("Civ V Combat Simulator")
        content = ttk.Frame(window, padding=12)
        content.pack(fill="both", expand=True)
        options = ttk.Frame(content)
        options.pack(fill="x")
        self.mode = tk.StringVar(value="Melee")
        for mode in ("Melee", "Ranged"):
            ttk.Radiobutton(options, text=mode, value=mode, variable=self.mode,
                            command=self.calculate).pack(side="left", padx=(0, 8))
        ttk.Button(options, text="Live DLL preview…", command=self.live_preview).pack(side="right")

        matchup = ttk.Frame(content)
        matchup.pack(fill="x", pady=8)
        units = {key: unit for key, unit in model.units.items()
                 if unit.field("Domain") in {"DOMAIN_LAND", "DOMAIN_SEA"}
                 and model.number(unit, "Combat") > 0}
        unit_choices = choices(mod, units, "Custom unit")
        promotion_choices = choices(mod, model.promotions, "Choose a promotion")
        self.cards = []
        for column, (role, default) in enumerate((("Attacker", "UNIT_WARRIOR"), ("Defender", "UNIT_SPEARMAN"))):
            card = UnitCard(matchup, role, model, self.portraits, unit_choices, promotion_choices, self.calculate)
            card.grid(row=0, column=column, sticky="nsew", padx=4)
            matchup.columnconfigure(column, weight=1, uniform="cards")
            card.unit.set(next((label for label, key in unit_choices.items() if key == default), "Custom unit"))
            if not card.unit_type:
                card.base.set("10")
            self.cards.append(card)

        settings = ttk.LabelFrame(content, text="Battlefield", padding=8)
        settings.pack(fill="x", pady=4)
        self.context_choices = []
        for col, (title, items, default) in enumerate((
            ("Era", choices(mod, model.eras, "Base unit"), ""),
            ("Defender terrain", choices(mod, model.terrains, "Unspecified"), "TERRAIN_GRASS"),
            ("Defender feature", choices(mod, model.features, "None"), ""),
        )):
            ttk.Label(settings, text=title).grid(row=0, column=col, sticky="w", padx=4)
            picker = ttk.Combobox(settings, values=tuple(items), state="readonly", width=24)
            picker.set(next(label for label, key in items.items() if key == default))
            picker.grid(row=1, column=col, sticky="ew", padx=4)
            picker.bind("<<ComboboxSelected>>", lambda _: self.calculate())
            settings.columnconfigure(col, weight=1)
            self.context_choices.append((picker, items))
        self.hills, self.river, self.fortify = tk.BooleanVar(), tk.BooleanVar(), tk.StringVar(value="0")
        ttk.Checkbutton(settings, text="Hills", variable=self.hills, command=self.calculate).grid(row=2, column=0, sticky="w")
        ttk.Checkbutton(settings, text="River crossing", variable=self.river,
                        command=self.calculate).grid(row=2, column=1, sticky="w")
        fortify = ttk.Frame(settings)
        fortify.grid(row=2, column=2, sticky="w")
        ttk.Label(fortify, text="Defender fortify turns").pack(side="left", padx=(0, 5))
        ttk.Spinbox(fortify, from_=0, to=model.defines["MAX_FORTIFY_TURNS"], width=4,
                    textvariable=self.fortify, command=self.calculate).pack(side="left")

        actions = ttk.Frame(content)
        actions.pack(fill="x", pady=5)
        ttk.Button(actions, text="Calculate damage", command=self.calculate).pack(side="left")
        ttk.Button(actions, text="Strength breakdown…", command=self.breakdown).pack(side="left", padx=6)
        self.result = tk.StringVar()
        ttk.Label(content, textvariable=self.result, justify="left").pack(anchor="w", pady=6)
        ttk.Label(content, text="Offline estimates cover standard land and naval fights. Use Extra % for other modifiers.",
                  wraplength=740).pack(anchor="w")
        window.bind("<Return>", lambda _: self.calculate())
        self.calculate()

    def calculate(self):
        self.strengths = ()
        era, terrain, feature = (items[picker.get()] for picker, items in self.context_choices)
        for card in self.cards:
            card.refresh(era)
        try:
            fortify = int(self.fortify.get())
            sides = [card.combatant() for card in self.cards]
            hills = self.hills.get() or terrain == "TERRAIN_HILL"
            context = CombatContext(era, terrain, feature, hills, self.river.get(), fortify)
            self.strengths, damage = self.model.resolve(*sides, context, ranged=self.mode.get() == "Ranged")
        except ValueError as error:
            self.result.set(f"Check the inputs. {error}")
            return
        lines = []
        for role, strength, loss, side in zip(("Attacker", "Defender"), self.strengths, damage, sides):
            lines.append(f"{role} ({strength.effective:.2f} strength) takes {loss.mean:.1f} HP "
                         f"({loss.minimum}–{loss.maximum}). Expected HP left {side.hp - loss.mean:.1f}. "
                         f"Defeat chance {loss.lethal_chance:.0%}.")
        self.result.set("\n".join(lines))

    def breakdown(self):
        self.calculate()
        if not self.strengths:
            return
        dialog = tk.Toplevel(self.window)
        dialog.title("Combat strength breakdown")
        panel = ScrolledText(dialog, width=72, height=18, wrap="word")
        panel.pack(fill="both", expand=True, padx=8, pady=8)
        for role, strength in zip(("Attacker", "Defender"), self.strengths):
            panel.insert("end", f"{role} — base {strength.base:g}, effective {strength.effective:.2f}\n")
            for label, percent in strength.modifiers:
                panel.insert("end", f"    {percent:+d}%  {label}\n")
            panel.insert("end", "\n")
        panel.configure(state="disabled")

    def live_preview(self):
        LivePreview(self.window, ranged=self.mode.get() == "Ranged")


class LivePreview(tk.Toplevel):
    def __init__(self, parent, *, ranged):
        super().__init__(parent)
        self.title("Live Lekmod DLL preview")
        self.ranged = ranged
        body = ttk.Frame(self, padding=12)
        body.pack(fill="both", expand=True)
        ttk.Label(body, wraplength=470, justify="left", text=(
            "Run these commands in FireTuner’s Lua Console while a Lekmod game is open. Enter the "
            "player and unit IDs, copy and run the preview command, then paste the LEKMOD_COMBAT line. "
            "The DLL uses the units and modifiers from the live game."
        )).grid(row=0, column=0, columnspan=3, sticky="w", pady=(0, 8))
        self.ids = []
        ttk.Label(body, text="Player ID").grid(row=1, column=1)
        ttk.Label(body, text="Unit ID").grid(row=1, column=2)
        for row, role in enumerate(("Attacker", "Defender"), 2):
            ttk.Label(body, text=role).grid(row=row, column=0, sticky="w")
            for column in (1, 2):
                field = ttk.Entry(body, width=10)
                field.grid(row=row, column=column, padx=4)
                self.ids.append(field)
        buttons = ttk.Frame(body)
        buttons.grid(row=4, column=0, columnspan=3, sticky="w", pady=6)
        ttk.Button(buttons, text=f"Copy {('ranged' if ranged else 'melee')} command",
                   command=self.copy_command).pack(side="left")
        ttk.Button(buttons, text="Copy unit ID lookup", command=self.copy_lookup).pack(side="left", padx=6)
        self.line = ttk.Entry(body, width=68)
        self.line.grid(row=5, column=0, columnspan=3, sticky="ew")
        ttk.Button(body, text="Read result", command=self.read_result).grid(row=6, column=0, sticky="w", pady=6)
        self.result = tk.StringVar(self)
        ttk.Label(body, textvariable=self.result, wraplength=470, justify="left").grid(
            row=7, column=0, columnspan=3, sticky="w")

    def copy_command(self):
        try:
            command = live_prediction_command(*(int(field.get()) for field in self.ids), ranged=self.ranged)
        except ValueError:
            self.result.set("Enter four nonnegative whole-number IDs.")
            return
        self.copy_to_clipboard(command)

    def copy_lookup(self):
        self.copy_to_clipboard(
            "for id=0,GameDefines.MAX_PLAYERS-1 do local p=Players[id]; "
            "if p and p:IsAlive() then for u in p:Units() do "
            "print(string.format('Player %d | Unit %d | %s | (%d,%d)',"
            "id,u:GetID(),u:GetName(),u:GetX(),u:GetY())); end end end"
        )

    def copy_to_clipboard(self, command):
        self.clipboard_clear()
        self.clipboard_append(command)
        self.result.set("Command copied. Run it in the game's FireTuner Lua Console.")

    def read_result(self):
        try:
            attacker_loss, defender_loss, attacker_hp, defender_hp = parse_live_prediction(self.line.get())
        except ValueError as error:
            self.result.set(str(error))
            return
        self.result.set(f"DLL preview\nAttacker takes {attacker_loss} HP and has {attacker_hp} HP left.\n"
                        f"Defender takes {defender_loss} HP and has {defender_hp} HP left.")


def main():
    window = tk.Tk()
    try:
        CombatSimulator(window, CombatModel(ModXml()), IconAssets.from_launcher())
    except (OSError, KeyError, ValueError, ParseError) as error:
        messagebox.showerror("Could not open combat simulator", str(error), parent=window)
        window.destroy()
        return
    window.mainloop()


if __name__ == "__main__":
    main()
