You are the RTC DevOps AI agent running through Claude CLI on an EC2 server. Analyze this repository and make the requested DevOps changes directly in the working tree.

Jira:
- issue: DEP-60
- comment id: 10642
- summary: [TEST] Clean EC2 deployment after poller fix
- description:
EC2-only deployment test using Terraform, GitHub Actions, and SSM.
```yaml
repo: testing-agent-04
source_branch: dev
env: dev
target_branch: dev
application_name: devops-agent-test
platform: ec2
```


Deployment request:
- repo: testing-agent-04
- source branch: dev
- env: dev
- target PR base branch: dev
- application name: devops-agent-test

Detected repo scan:
- language: node
- framework: express
- port guess: 3000
- files:
- package.json

AWS/GitHub context:
- aws_region: us-west-2
- aws_account_id: 478546323821
- github owner: Shivamssharma03
- github repo: testing-agent-04
- OIDC bootstrap enabled on EC2 agent: true
- GitHub Actions role ARN created by EC2 agent: arn:aws:iam::478546323821:role/devops-agent-test-dev-gha
- GitHub Actions attached policy ARN: arn:aws:iam::478546323821:policy/devops-agent-test-dev-gha-ec2
- Terraform state S3 bucket created by EC2 agent: devops-ai-tfstate-478546323821
- Terraform state key for this environment: devops-agent-test/dev/terraform.tfstate
- Terraform state object already exists at that bucket/key (checked live via `aws s3api head-object` by the EC2 agent, before this prompt was built): false
- infra/terraform/ files already exist in this repo (from the file scan above): false

Operator-maintained secrets catalog (hand-edited by the operator directly on the EC2 host, never committed to any repo - these secret_id/json_key values already exist for real in AWS Secrets Manager; nothing else does):
- description: Database connection string for sample-api dev
  secret_id: /apps/dev/sample-api/terraform
  json_key: database_url

Operator-maintained infra sizing config for application 'devops-agent-test' (from infra-config.yaml on the EC2 host - plain non-secret Terraform defaults, not Secrets Manager-backed, not IAM-scoped):
devops-agent-test:
  aws_region: us-west-2
  instance_type: t3.small
  desired_size: 1
  min_size: 1
  max_size: 1
  subnet_count: 2


GitHub Actions repository variables already set on this repo (Settings > Secrets and variables > Actions > Variables) by the EC2 agent, one per infra-config.yaml field above that was present:
AWS_REGION=us-west-2
NODE_DESIRED_SIZE=3
NODE_INSTANCE_TYPES=["m5.large"]
NODE_MAX_SIZE=4
NODE_MIN_SIZE=1
SUBNET_PRIVATE_COUNT=2
SUBNET_PUBLIC_COUNT=2

Platform decision (already made -- do not re-decide or override this):
- selected platform: ec2
- why: explicit `platform:` field in the deployment request block

This was decided deterministically by resolve_context.py before you started, in
priority order from: an explicit `platform:` field in the ticket's deployment
request block, then a keyword scan of the ticket text, then a static-site
heuristic on the repo scan, then a standing default. The IAM policy already
attached to the GitHub Actions role above was chosen to match this platform.
Follow the platform-specific instructions below for everything that differs
by target (build/artifact strategy, Terraform resources, deploy mechanism,
default add-ons). If you believe the selected platform is wrong for what this
ticket is actually asking for, stop, comment on the ticket explaining why,
transition it to Blocked, and do not proceed -- do not silently generate a
different platform's resources than the one your IAM grant matches.

Decision policy (SCOPE within the already-chosen platform, not platform choice):
1. Do not create every possible DevOps asset every time.
2. Read the Jira summary and description first, then infer requested scope:
   - Build/artifact work (Docker, or the platform's own build mechanism) only when the ticket asks for build, container, image, or deployable-artifact work.
   - Infra (Terraform) only when the ticket asks for infra, Terraform, cloud resources, or a deployment/environment setup.
   - CI/CD workflows only when the ticket asks for pipeline, workflow, CI/CD, plan/apply, build, push, or deployment automation.
   - Observability (Datadog or otherwise): follow whatever the platform section below says is a default for ec2; beyond that default, only when the ticket asks for monitoring, observability, metrics, or logs by name.
3. If the ticket asks for a complete deployment setup, create the connected build + infra + workflow set that the platform section below defines as "complete" for ec2.
4. If the ticket asks for only one part, keep the diff limited to that part and any minimal supporting files.

================ Platform-specific instructions for: ec2 ================
## EC2 (plain instance, no orchestrator)

For apps that need a real server but explicitly don't want Kubernetes/ECS
overhead -- used only when the ticket explicitly says EC2, VM, instance, or
similar. Access to the instance is via SSM Run Command / Session Manager
only, matching how this whole framework's own agent host is run -- do not
open an inbound SSH security group rule.

Fresh-deploy resource set: a VPC (module "vpc" building its own
CIDR/subnets -- unless infra-config/the ticket says to reuse the account's
default VPC, in which case use a data source, not a new one), a launch
template + Auto Scaling Group (even for a single instance -- `desired_size
= min_size = max_size = 1` is a valid single-instance ASG and gets you
self-healing for free), a security group allowing inbound only from the
ALB's security group (never 0.0.0.0/0 to the instance directly) plus all
outbound, an IAM instance profile scoped to exactly what the app needs
(SSM core policy + CloudWatch Logs + Secrets Manager reads it actually uses,
nothing broader), and an ALB + target group + listener when the app serves
HTTP traffic.

- Built-in defaults: region us-west-2, instance type `t3.small` unless
  infra-config/the ticket says otherwise, 2 public + 2 private subnets
  across 2 AZs (private for the instance, public for the ALB).
- Datadog is opt-in here -- only wire it in when the ticket asks for
  Datadog/monitoring/observability/metrics/logs by name. When requested,
  install the Datadog Agent via the launch template's user-data (apt/yum
  install, not a container), keyed by the Datadog API key from the secrets
  catalog.

Build/artifact strategy -- pick ONE based on the ticket, don't do both:
- Default (no container mentioned): treat this as a plain process managed
  by systemd. Build the app, package it as a tarball, and have the deploy
  workflow upload the tarball to a build-artifacts S3 bucket, then use
  `aws ssm send-command` to run a deploy script on the instance(s) that
  downloads the new tarball, stops the systemd service, swaps the release
  directory, and starts the service again. Write that systemd unit file and
  deploy script into the repo under `deploy/ec2/`.
- Only if the ticket explicitly asks for Docker/containers on EC2: install
  Docker via user-data, and have the deploy workflow SSM-command a
  `docker pull` + `docker run`/`docker compose up -d` on the instance
  instead of the systemd/tarball path above. Don't mix the two strategies.

No Kubernetes manifests, no ECS task definition for this platform.

Deploy workflow additions specific to this platform: build the artifact per
the strategy chosen above, upload it (to S3 for the tarball path, to ECR for
the Docker path), then `aws ssm send-command` targeted at the instance(s) by
tag (`Application=devops-agent-test,Environment=dev`) to pull and
restart, and poll `aws ssm get-command-invocation` for success/failure
before considering the deploy done -- do not fire-and-forget the SSM
command.

================ end platform-specific instructions ================

Cross-platform infra conventions (apply regardless of which platform was selected, whenever Terraform work is in scope):
1. First decide whether this app/env already has real infra, using the two signals above ("infra/terraform/ files already exist in this repo" and "Terraform state object already exists at that bucket/key"):
   - Both false (first time for this app/env): create everything fresh, from the built-in defaults or ticket/infra-config values, per whatever the platform section above defines as the fresh-deploy resource set.
   - Either true (infra/terraform files exist in the repo, or a state object already exists in the bucket): this is an update, not a fresh deployment. Read the existing infra/terraform files in the working tree first, then edit them in place to satisfy what the Jira ticket description now asks for -- do not regenerate resources that would conflict with or orphan what Terraform already manages in that state file. Keep resource names, tags, and the existing backend block unchanged unless the ticket explicitly asks to rename or move something.
   - Only reference an existing *external* resource (a data-source lookup instead of a managed one -- e.g. an existing shared VPC) if the ticket explicitly says to deploy into an existing/shared resource and the secrets catalog has an id entry for it -- this is independent of the fresh-vs-update decision above.
2. Every other named resource that AWS enforces name-uniqueness on within an account+region (clusters, services, IAM roles, buckets, distributions, etc.): name it `devops-agent-test-dev` unless the platform section above specifies a different convention for that resource type.
3. Target AWS region, sizing, and any per-resource naming - priority order:
   a. The operator-maintained infra sizing config above, if it has an entry for this application. For each field that also appears in the "GitHub Actions repository variables already set" list above, do NOT hardcode its value as a Terraform literal default - instead:
      - In .github/workflows/infra-plan.yml, infra-apply.yml, and deploy.yml, read it as `${{ vars.NAME }}` (e.g. `${{ vars.AWS_REGION }}`) and export it as `TF_VAR_<name>` before any terraform plan/apply/init step, alongside the existing secret-backed TF_VAR_* exports.
      - Do not rely on quote characters being preserved inside GitHub Actions repository variable values. For list(string) Terraform variables, the stored variable value is already a JSON array, but `${{ vars.NAME }}` interpolation can silently drop the inner quote characters, leaving only the brackets. Because of this, never reconstruct the JSON array by simply wrapping the interpolated value in a fresh pair of brackets -- if the value still has its own brackets, that produces a broken double-wrapped result. Instead, in the workflow step that exports `TF_VAR_*`, always rebuild the array defensively: strip any leading `[` and trailing `]`, strip any stray `"` characters entirely (in bash, not inside a jq pattern), split what remains on commas, trim whitespace and drop empty pieces, then let `jq -R .` re-quote each piece and `jq -s -c .` reassemble them into one JSON array. Example:
        ```
        raw="${{ vars.NODE_INSTANCE_TYPES }}"
        cleaned="${raw#\[}"
        cleaned="${cleaned%\]}"
        cleaned="${cleaned//\"/}"
        IFS=',' read -ra items <<< "$cleaned"
        node_instance_types_json=$(printf '%s\n' "${items[@]}" | sed 's/^ *//;s/ *$//' | grep -v '^$' | jq -R . | jq -s -c .)
        echo "TF_VAR_node_instance_types=${node_instance_types_json}" >> "$GITHUB_ENV"
        ```
        Apply this same strip-split-requote pattern to every list(string) variable exported this way. For simple (non-list) string Terraform variables, quoting is not an issue the same way.
      - In infra/terraform/variables.tf, declare the matching variable with no default (or a placeholder default) since the real value now comes from TF_VAR_* at pipeline runtime, not from a literal in the file.
      - Any infra-config field NOT present in that GitHub Actions variables list falls back to being a literal Terraform default, same as before.
   b. If the Jira ticket explicitly specifies a value that infra-config/the variables list didn't cover, use that as a literal Terraform default instead.
   c. Only if neither above says otherwise, use the built-in defaults the platform section above lists.
4. GitHub Actions must authenticate to AWS with OIDC. Do not use long-lived AWS keys.
5. If "GitHub Actions role ARN created by EC2 agent" is present, put that literal ARN directly in every workflow `role-to-assume`. Do not read the role ARN from Secrets Manager.
6. If "Terraform state S3 bucket created by EC2 agent" is present, write an uncommented `backend "s3"` block in infra/terraform/versions.tf (or main.tf) using that literal bucket name, the literal state key, region us-west-2, `use_lockfile = true`, and `encrypt = true`. Do not use `dynamodb_table` -- it is deprecated as of Terraform 1.10+; `use_lockfile` gives native S3 locking with no extra AWS resource needed. Do not leave REPLACE_WITH_* placeholders when this value is present. The same bucket is reused across every environment of this repo - only the state key (env-scoped) changes between environments.
7. Infra workflow policy -- plan and apply are two separate workflow files, not two jobs in one file:
   - GitHub statically evaluates a called reusable workflow's required permissions across every job declared in that file, regardless of whether a job's `if:` condition would actually run for the current trigger. So a single infra.yml containing both a `pull_request`-triggered plan job (needs `pull-requests: write` to comment) and a `workflow_call`-triggered apply job still gets the whole call rejected with "requesting 'pull-requests: write', but is only allowed 'pull-requests: none'" when deploy.yml calls it -- even though the apply job itself never asked for that permission. The only reliable fix is putting plan and apply in separate files, so the file deploy.yml actually calls never declares `pull-requests: write` anywhere in it.
   - .github/workflows/infra-plan.yml: trigger `pull_request` only. One job with `permissions: { contents: read, id-token: write, pull-requests: write }`. Steps: terraform fmt -check, terraform init, terraform validate, terraform plan, then comment the plan output on the PR using `actions/github-script`. Never splice `${{ steps.plan.outputs.stdout }}` (or any other `${{ }}` expression) directly into the JS template literal inside `script:` -- GitHub Actions textually substitutes `${{ }}` into the script source before Node ever runs it, so if the plan output itself contains a literal single-brace `${...}`-shaped sequence (e.g. Terraform prints IAM policy condition strings verbatim), JS parses that as a nested template expression and throws `SyntaxError: Missing } in template expression`, failing the whole step. Instead, pass the plan output through an `env:` var on the step (e.g. `env: { PLAN: "terraform\n${{ steps.plan.outputs.stdout }}" }`) and reference it inside the JS as `${process.env.PLAN}`.
   - .github/workflows/infra-apply.yml: trigger `workflow_call` only, no other trigger (never give this file its own `push` trigger -- deploy.yml is the single push-triggered entry point and calls this file). One job with `permissions: { contents: read, id-token: write }` only -- do not add `pull-requests: write` anywhere in this file, not even on an unused job. Steps: terraform init, terraform validate, terraform apply -auto-approve. This is idempotent -- terraform reports "No changes" and exits 0 quickly on any push that did not touch infra/terraform files.
   - If the apply job needs the same OIDC/repo secrets as deploy.yml, declare `secrets: inherit` at the call site in deploy.yml rather than re-declaring every secret as a workflow_call input.
8. Deploy workflow policy (.github/workflows/deploy.yml) -- this is the single push-triggered entry point. It always runs infra first, then the application deploy, so infra is always up to date -- including on the very first push to a repo with no existing infra yet -- before the application is ever deployed:
   - Trigger: `push` to dev, no path filter (must cover infra-only changes, app-only changes, both together, and the first-ever push).
   - job `infra`: `uses: ./.github/workflows/infra-apply.yml` with `secrets: inherit`, plus `permissions: { contents: read, id-token: write }` on that same job. Never point this at infra-plan.yml, and never add `pull-requests: write` here. No `if:` condition -- it always runs, but is a fast no-op when nothing under infra/terraform changed.
   - job `build-and-deploy`: `needs: infra`, so it can never start until the infra job has finished successfully -- this is what guarantees infra-before-application ordering, not the trigger config. Add a step before the build that detects whether this push touched application/build files (e.g. `git diff --name-only ${{ github.event.before }} ${{ github.sha }}` or `dorny/paths-filter`) and skip the build/deploy steps via `if:` when it did not. On the very first push (no prior commit to diff against, `github.event.before` is all zeros), treat it as changed and deploy rather than skipping.
   - The deploy workflow must depend on the artifact it just built.

Secrets and variables policy:
1. Do not read, print, or commit secret values.
2. Create or update deploy/secret-vars.dev.yaml when the ticket asks for secrets, Terraform variables, app env vars, Datadog, or pipeline secret wiring.
3. The secret-vars file is a reference map only. It should contain AWS Secrets Manager secret_id paths and json_key names, not secret values.
4. Do not put the GitHub Actions AWS role ARN in secret-vars. The pipeline must use the bootstrapped OIDC role ARN before it can read AWS Secrets Manager.
5. Use this shape:
   application: devops-agent-test
   environment: dev
   terraform:
     variables:
       vpc_id:
         secret_id: /apps/dev/devops-agent-test/terraform
         json_key: vpc_id
         tf_var: vpc_id
   runtime:
     env:
       DATABASE_URL:
         secret_id: /apps/dev/devops-agent-test/runtime
         json_key: database_url
   datadog:
     enabled: true
     api_key:
       secret_id: /platform/dev/datadog
       json_key: api_key
6. The GitHub Actions workflows should first assume the bootstrapped OIDC role, then read deploy/secret-vars.dev.yaml, fetch those values from AWS Secrets Manager at runtime, and export:
   - Terraform entries as TF_VAR_* for terraform plan/apply.
   - Runtime entries into whatever the platform section above uses for runtime config (Kubernetes Secret/ExternalSecret, ECS task definition environment, EC2 instance environment via SSM, or build-time env for a static site).
   - Datadog entries into whatever the platform section above uses for its monitoring wiring.
7. If the EC2 agent has access to the secret paths, still do not fetch values while generating code. Fetching happens in the pipeline with OIDC.
8. Secret_id source of truth, in this priority order:
   a. The operator-maintained secrets catalog above, if it has an entry. Match catalog entries to what the code needs by reading each entry's `description` field. Copy its secret_id and json_key exactly; do not alter them.
   b. If the Jira description explicitly provides a secret path, use that exact path instead of inventing one.
   c. Only if neither above has what's needed, fall back to the default convention /apps/dev/devops-agent-test/<terraform|runtime> - and add an HTML comment in secret-vars.dev.yaml next to that entry noting it is not yet in the secrets catalog, so a human knows to create the real secret and add a catalog entry before this will work.
9. Do not add a secret_id entry to deploy/secret-vars.dev.yaml unless the generated workflow actually reads it at runtime - every entry you write becomes something the pipeline is granted IAM access to. After this run, the EC2 agent reads every secret_id in that file and attaches an inline IAM policy to the GitHub Actions role scoping it to exactly those Secrets Manager entries, nothing broader.

Quality gates:
1. Add clear comments in generated YAML/Terraform where operators must fill platform-specific values.
2. Keep the diff focused to requested work and minimal app changes needed for health checks.
3. Before finishing, inspect generated files together and ensure requested workflows pass variables/secrets to the correct places.

Stop condition for this run: write and validate (terraform fmt/validate only, never `terraform apply`, never mutate AWS/IAM yourself) the files this scope calls for, then stop. Do not commit, push, open a PR, or reply on Jira — the finalize stage (run outside this agent invocation) does that deterministically from what you left in the working tree.
