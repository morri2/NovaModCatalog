"""Resolve and cache Civ V portrait images for a Tk window."""

from functools import lru_cache

from PIL import Image, ImageTk

from .mod_art import LOAD_ERRORS


class Portraits:
    @classmethod
    def for_widget(cls, widget, mod, assets):
        window = widget.winfo_toplevel()
        if not hasattr(window, "_portrait_loaders"):
            window._portrait_loaders = {}
        key = (mod, assets)
        if key not in window._portrait_loaders:
            window._portrait_loaders[key] = cls(window, mod, assets)
        return window._portrait_loaders[key]

    def __init__(self, master, mod, assets, *, cache_size=2048):
        self.mod = mod
        load_icon = lru_cache(maxsize=cache_size)(assets.load_icon)

        @lru_cache(maxsize=cache_size)
        def photo(region, pixels, upscale):
            image = load_icon(region)
            if image.size != (pixels, pixels) and (upscale or max(image.size) > pixels):
                image = image.resize((pixels, pixels), Image.Resampling.LANCZOS)
            return ImageTk.PhotoImage(image, master=master)

        self.photo = photo
        self.cached_for_row = lru_cache(maxsize=cache_size)(self.for_row)

    def for_row(self, row, pixels, *, sizes=(), use_defaults=False, upscale=True, on_error=None):
        for size in dict.fromkeys((pixels, *sizes)):
            try:
                region = self.mod.resolve_icon(row, size, use_defaults=use_defaults)
                if region:
                    return self.photo(region, pixels, upscale)
            except LOAD_ERRORS as error:
                if on_error:
                    on_error(error)
        return None
