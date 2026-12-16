# OpenShift Deployment

The following instructions will guide you through deploying the FiberMorph Streamlit application on an OpenShift cluster.
This includes building the docker image, pushing it to DockerHub, and creating the necessary OpenShift resources.

In the future, a GitHub Action workflow will be added to automate the process of building, pushing, and deploying the
application whenever a yet-to-be-determined tag or release is created.

## OpenShift Setup
- Create a new project in OpenShift for the FiberMorph application.
- Create a Secret named `dockerhub-pull` with the lsatsrciresearch team DockerHub pull credentials (available in passwordstate). This will allow OpenShift to pull the image from DockerHub.
- Create a secret to hold the secrets.toml file with the Okta configuration. First make sure you're logged into the 
  Openshift cluster--copy the login command from the OpenShift web console--and have the fibermorph project selected.
  `oc project` will show your currently selected project, and `oc project <project-name>` will switch to the 
  specified project. Then run the following command to create the secret (note that this only needs to be done one 
  time):
   ```bash
   oc create secret generic secrets-toml --from-file=.streamlit/secrets.toml
   ```

## Build and Push Docker Image
1. Switch to the docker-container driver to enable building multi-arch images. 
   If you haven't already created a builder instance, you can do so with the following command:
      ```bash
      docker buildx create --name multiarch --driver docker-container --bootstrap --use
      ```
   If you have already created the builder instance, you can switch to it with:
      ```bash
      docker buildx use multiarch
      ```
2. Build the multi-arch Docker image locally and then push to DockerHub:
   ```bash
   docker buildx build \
    --platform linux/amd64,linux/arm64 \
    --tag lsatsrciresearch/fibermorph:latest \
    --push .
   ```
3. After running the build, you can switch back to the default docker builder with:
      ```bash
      docker buildx use default
      ```


## Deploy to OpenShift
1. Install the OpenShift CLI (`oc`) if you haven't already.
2. Log in to your OpenShift cluster using the `oc login` command (the easiest way to obtain this is to log in to the OpenShift web console and copy the command from there).
3. Switch to the project you created for FiberMorph:
    ```bash
    oc project <your-project-name>
    ```
4. Install the helm chart for the FiberMorph application:
    ```bash
   helm install {release} charts/fibermorph -f charts/fibermorph/values/values-{release}.yaml
   ```
   OR if the release was previously installed, upgrade it with:
    ```bash
   helm upgrade {release} charts/fibermorph -f charts/fibermorph/values/values-{release}.yaml
   ```
   
