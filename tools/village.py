"""Makes every model in art/models/village. All: python tools/village.py. Some: python tools/village.py home_ tea
Then: "$GODOT" --headless --path . --import, and "$GODOT" --headless --path . res://tools/village_scene.tscn puts them in the scenes."""
import sys, os
from village_kit import OUT
import village_homes as homes, village_props as props, village_places as places, village_market as market, village_farm as farm, village_bridges as bridges, village_work as work, village_far as far, village_fish as fish, village_stars as stars, village_jobs as jobs, village_tales as tales, village_retro as retro
JOBS = {k: (lambda k=k, v=v: homes.home(k, **v)) for k, v in homes.build().items()}
JOBS.update(props.PROPS); JOBS.update(places.PLACES); JOBS.update(market.MARKET); JOBS.update(farm.FARM); JOBS.update(bridges.BRIDGES); JOBS.update(work.WORK); JOBS.update(far.FAR); JOBS.update(fish.FISH); JOBS.update(stars.JOBS); JOBS.update(jobs.JOBS); JOBS.update(tales.TALES); JOBS.update(retro.RETRO)
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); want = sys.argv[1:]
    for name, job in JOBS.items():
        if not want or any(name.startswith(w) for w in want):
            job()
