# Cloud Infra
Infra AI configuration and helper functions

Folders:
* `./utilities`: Contains utility scripts. 

## Gcloud Setup

- `gcloud config configuration list`: Switch between project profiles
- `gcloud config create <config>`: Set up config
- `gcloud config configurations activate <config>` 
- `gcloud config get-value project` # Get the project
- `gcloud auth application-default set-quota-project <project>`
- `gcloud auth application-default login ` # web browser will open; login to the console for this project
- Change default Compute Engine zone: `gcloud config set compute/zone NAME`.
- Change default Compute Engine region `gcloud config set compute/region NAME`.
- Run `gcloud cheat-sheet` to see a roster of go-to `gcloud` commands.

```sh
  gcloud compute reservations list --project=$PROJECT_ID
  gcloud compute instance-templates create a2-highgpu-1g-dws-flex \
          --machine-type="a2-highgpu-1g" --provisioning-model=FLEX-START \
          --max-run-duration=2h --instance-termination-action=DELETE
  gcloud compute instance-templates create a2-highgpu-1g-dws-flex \
          --machine-type="a2-highgpu-1g" --provisioning-model=FLEX_START \
          --max-run-duration=2h --instance-termination-action=DELETE
  gcloud compute instance-templates create a2-highgpu-1g-dws-flex \
          --machine-type="a2-highgpu-1g" --max-run-duration=2h --instance-termination-action=DELETE
  gcloud compute reservations list --project=$PROJECT_ID
  gcloud compute instance-templates describe a2-highgpu-1g-dws-flex
  gcloud compute instance-templates describe a2-highgpu-1g-dws-flex --PROVISIONING_MODEL="FLEX_START"
  gcloud compute instance-templates create a2-highgpu-1g-dws-flex \
          --machine-type="a2-highgpu-1g" --max-run-duration=2h --instance-termination-action=DELETE --provisioning-model=FLEX_START
  gcloud compute instance-templates create a2-highgpu-1g-dws-flex \
          --machine-type="a2-highgpu-1g" --max-run-duration=2h --instance-termination-action=DELETE --provisioning-model=SPOT
  gcloud compute instance-templates delete a2-highgpu-1g-dws-flex
  gcloud components install terraform-tools
```

## Stepwise creation of instances

### Step 1: Create Instance Template
```sh
gcloud alpha compute instance-templates create dws-flex \
      --instance-termination-action=DELETE \
      --project=gpu-launchpad-playground \ 
      --image=projects/ml-images/global/images/c0-deeplearning-common-cu122-v20240922-debian-11-py310 \
      --instance-template-region=us-central1 \
      --machine-type=a3-highgpu-1g \
      --maintenance-policy=TERMINATE \
      --max-run-duration=1d \
      --provisioning-model=FLEX_START \
      --reservation-affinity=none
```

### Step 2: Create a Managed Instance Group (MIG)
```sh
  gcloud compute instance-groups managed create a3-high-1g \
      --project=gpu-launchpad-playground \
      --template=https://www.googleapis.com/compute/alpha/projects/gpu-launchpad-playground/regions/us-central1/instanceTemplates/dws-flex  \
      --size=0 \
      --region=us-central1 \
      --target-distribution-shape=any-single-zone \
      --instance-redistribution-type=none  \
      --default-action-on-vm-failure=do_nothing
```

### Step 3: Execute the group with a size

```sh
  gcloud beta compute instance-groups managed resize-requests create dws-flex-resized \ 
     --resize-request=resize-request  \
     --resize-by=1 \
     --requested-run-duration=10m \
     --region=us-central1 \
     --project=gpu-launchpad-playground
```
