# How the pictures are made

Every picture on this profile is drawn in Ruby with [asobi](https://github.com/Hayato1031/asobi).

```sh
bundle install
bundle exec ruby art/build.rb          # draws everything into assets/
bundle exec ruby art/build.rb hero     # or only some
bundle exec ruby art/fetch.rb          # counts the commits again (needs gh, signed in)
```

| File | What it is |
| --- | --- |
| [`studio.rb`](studio.rb) | Places asobi's pictures on a canvas and loops them with CSS, so each piece is one SVG with no script (GitHub does not run scripts in images). Every piece is drawn twice, for the dark and the light theme. |
| [`sketches/`](sketches) | One file for each piece: the banner, the latest commit, the clock, the tree rings, the 365 days, the year, the punch card, the repositories, the pull requests, the stars, the city, the tide, the seeds, the moiré, the buttons and the ruler. |
| [`data/activity.json`](data/activity.json) | What the data pictures draw: totals only (commits by month, day, hour and weekday, bytes of each language, the dates of stars received, the latest commit), never the name of a private repository. |
| [`fetch.rb`](fetch.rb) | Writes that file from the GitHub API. |
| [`data/seeds.json`](data/seeds.json) and [`plant.rb`](plant.rb) | The seeds visitors plant by opening an issue titled `seed` ([`seed.yml`](../.github/workflows/seed.yml) answers and closes it). |
| [`play/`](play) | Two sketches written as plain asobi, to open in the [playground](https://asobi.myura.me/playground). |

## Redrawn every hour

[`.github/workflows/redraw.yml`](../.github/workflows/redraw.yml) runs every hour (and by hand from the Actions tab): it counts the commits again, redraws the pictures and commits what changed.

The counts include private repositories, so the workflow needs a token that can see them. Add it as a repository secret named `PROFILE_TOKEN`: a fine-grained token with read-only access to *Metadata* and *Contents* of all repositories, or a classic token with the `repo` scope. Without the secret, the workflow still redraws the pictures but leaves the data as it is.

Loops stop for people who ask their system for less motion.
