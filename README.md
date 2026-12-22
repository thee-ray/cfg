# cfg

My dotfiles. Each config lives in `configs/<name>` and is symlinked into home at the path given for it in `links`. Needs [just](https://github.com/casey/just).

- New machine: `just link`
- Start tracking a config: `just add <name> <path>`, then `just pull <name>`
