# veeam

Basic Ansible playbooks for Veeam Backup & Replication v13, using the VBR REST API (port 9419).
Everything runs from the control node against the API. Only dependency: `community.hashi_vault`
(installed with `--no-deps`) to read the API credentials from Vault.

## Layout

```
.
├── Makefile
├── requirements.yaml
└── ansible/
    ├── ansible.cfg
    ├── inventory.yaml
    ├── vars/veeam.yaml        # host, port, API revision
    ├── vars/flr.yaml          # file restore settings and restore targets
    ├── tasks/                 # shared: login, logout, job/restore point/credentials lookup, FLR mount
    └── playbooks/
        ├── server_info.yaml
        ├── list_jobs.yaml
        ├── start_job.yaml
        ├── stop_job.yaml
        ├── toggle_job.yaml
        ├── list_sessions.yaml
        ├── list_repositories.yaml
        ├── list_restore_points.yaml
        ├── browse_files.yaml
        └── restore_files.yaml
```

## Setup

1. Set `veeam_host` in `ansible/vars/veeam.yaml`.
2. Set `veeam_api_version` to match the VBR build:
   `1.3-rev0` (13.0.0), `1.3-rev1` (13.0.1), `1.3-rev2` (13.1).
3. Install the collection: `make deps` (`ansible-galaxy collection install --no-deps`),
   plus the `hvac` Python library on the control node.
4. Store the API account in Vault (KV v2), by default at `secret/veeam/api`
   (`veeam_vault_mount` / `veeam_vault_path` in `ansible/vars/veeam.yaml`):

```sh
vault kv put secret/veeam/api username='DOMAIN\svc_ansible' password='...'
```

5. Point Ansible at Vault before running a target:

```sh
export VAULT_ADDR=https://vault.example.local:8200
export VAULT_TOKEN=...        # or any auth method supported by community.hashi_vault
```

The account needs the Veeam Backup Operator role (or Administrator for enable/disable).

## Usage

```sh
make server-info                       # test access
make list-jobs                         # all jobs
make list-jobs JOB=Unix                # name filter
make start-job JOB="Unix-Prod"         # manual incremental, waits for the result
make start-job JOB="Unix-Prod" FULL=true WAIT=false
make stop-job JOB="Unix-Prod"
make disable-job JOB="Unix-Prod"
make enable-job JOB="Unix-Prod"
make list-sessions LIMIT=50
make list-repositories
make check                             # syntax check
```

`start-job` exits non-zero when the session ends as `Failed`, so it can be chained in a pipeline.

## File restore to another server

Replaces the TSM backup/restore used to move files between servers: Veeam mounts the
source backup and copies the files to the target itself. The source and target servers
never talk to each other.

```sh
make list-restore-points SRC=srv01
make browse-files SRC=srv01 BROWSE_PATH=/etc/app
make restore-files SRC=srv01 DST=srv02 PATHS=/etc/app/app.conf,/opt/app/data TARGET_PATH=/tmp/restore
make restore-files SRC=srv01 DST=srv02 PATHS=/etc/app TARGET_PATH=/etc/app MODE=Overwrite BEFORE=2026-11-28T00:00:00Z
```

- `MODE=Keep` (default) restores next to existing files with a `_RESTORED_<date>_` prefix; `Overwrite` replaces them.
- `BEFORE` picks the latest restore point created before that date; without it, the latest point is used.
- Each target (`DST`) must be declared in `veeam_flr_targets` (`ansible/vars/flr.yaml`) with the VBR
  credentials record used to connect to it and its `targetHost` object.
- The backup is always unmounted at the end; auto-unmount after 30 idle minutes is a safety net.
- The target must be reachable from the Veeam mount server.

## Notes

- `veeam_validate_certs` is `false` by default; set it to `true` once the VBR certificate is trusted.
- The token is revoked at the end of every playbook (`tasks/logout.yaml`).
