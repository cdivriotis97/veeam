# veeam

Basic Ansible playbooks for Veeam Backup & Replication v13, using the VBR REST API (port 9419).
Everything runs from the control node against the API: no agent, no extra collection.

## Layout

```
.
├── Makefile
├── requirements.yaml
└── ansible/
    ├── ansible.cfg
    ├── inventory.yaml
    ├── vars/veeam.yaml        # host, port, API revision
    ├── tasks/                 # shared: login, logout, find_job, wait_session
    └── playbooks/
        ├── server_info.yaml
        ├── list_jobs.yaml
        ├── start_job.yaml
        ├── stop_job.yaml
        ├── toggle_job.yaml
        ├── list_sessions.yaml
        └── list_repositories.yaml
```

## Setup

1. Set `veeam_host` in `ansible/vars/veeam.yaml`.
2. Set `veeam_api_version` to match the VBR build:
   `1.3-rev0` (13.0.0), `1.3-rev1` (13.0.1), `1.3-rev2` (13.1).
3. Provide credentials at runtime:

```sh
export VEEAM_USERNAME='DOMAIN\svc_ansible'
read -rs VEEAM_PASSWORD && export VEEAM_PASSWORD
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

## Notes

- `veeam_validate_certs` is `false` by default; set it to `true` once the VBR certificate is trusted.
- The token is revoked at the end of every playbook (`tasks/logout.yaml`).
