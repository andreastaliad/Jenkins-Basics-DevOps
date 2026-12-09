# Jenkins Basics Exercise -- DevOps


Welcome to the **Jenkins Basics Exercise**. Follow the steps below to practice writing a `Jenkinsfile` using a Spring Boot web application.

**Please do not copy paste code, write it so you will learn it**

## Prerequisites & Setup

1. **Fork the repository and change repository visibility to PRIVATE**

2. **Docker:** Install [Docker](https://docs.docker.com/get-docker/).

3. **Jenkins:** Have a running [Jenkins](https://www.jenkins.io/doc/book/installing/) server. It can be installed locally or run in a Docker container.
   * Jenkins must be able to use Docker, because your pipeline will build images.
     * **Local:**
       ```bash
       sudo usermod -aG docker jenkins
       sudo systemctl restart jenkins
       ```
     * **Docker:** Treat the Jenkins container as its own server, with its **own** Docker inside it, so the images your pipeline builds live there and **not** on your computer. Start it with this command:
       ```bash
       docker run -d --name jenkins -p 8081:8080 --privileged -u root \
         -v jenkins_home:/var/jenkins_home \
         -v jenkins_docker:/var/lib/docker \
         --entrypoint sh jenkins/jenkins:lts -c '
           command -v dockerd || (apt-get update && apt-get install -y docker.io && usermod -aG docker jenkins)
           dockerd > /var/log/dockerd.log 2>&1 &
           export HOME=/var/jenkins_home
           exec setpriv --reuid=jenkins --regid=jenkins --init-groups /usr/bin/tini -- /usr/local/bin/jenkins.sh'
       ```
       What it does, every time the container starts:
       * It installs Docker, only the first time, and lets the user `jenkins` use it.
       * It starts Docker (`dockerd`) as `root`. Docker needs `--privileged` to run inside a container, and the volume `jenkins_docker` to keep its images.
       * It starts Jenkins as the user `jenkins`, like the normal image does.

       The first start takes a few minutes, because it installs Docker. Later you only need `docker start jenkins`. Test it. You should see an empty list, because this Docker is **not** the one on your computer:
       ```bash
       docker exec jenkins docker images
       ```

4. **Your SSH Key:** You need **two** SSH keys, one for you and one for Jenkins. This one is **yours** and you use it to push your commits. If you already have one in GitHub, go straight to the test.
   * Create the key on your computer:
     ```bash
     ssh-keygen -t rsa -b 4096 -f ~/.ssh/github
     ```
   * Print the **public** key and add it to your GitHub account as an **SSH key** (*not* a GPG key). Go to [*Settings > SSH and GPG keys*](https://github.com/settings/keys) and click *New SSH key*.
     ```bash
     cat ~/.ssh/github.pub
     ```
   * Add the following lines to the file `~/.ssh/config` (create it if it does not exist), so git knows which key to use:
     ```
     Host github.com
        HostName github.com
        User git
        IdentityFile ~/.ssh/<myPrivateKey>
        IdentitiesOnly yes
     ```
   * Test it using the following command:
     ```bash
     ssh -T git@github.com
     ```
     > **Troubleshooting:** If you see `Permission denied (publickey)`, check your `~/.ssh/config` and that the **public** key is in GitHub.

5. **Jenkins SSH Key:** This one is for **Jenkins**, which uses it to read your repository. Create the key **where Jenkins runs**, as the user `jenkins`.
   * Open a terminal as the user `jenkins`. **Only** this step depends on how you run Jenkins:
     * **Local:**
       ```bash
       sudo -u jenkins -H bash
       ```
     * **Docker:**
       ```bash
       docker exec -it -u jenkins jenkins bash
       ```
   * In that terminal, create the key. From here on, the steps are the **same** for Local and Docker:
     ```bash
     ssh-keygen -t rsa -b 4096
     ```
     It asks you three questions. Press `Enter` to all of them:
     * `Enter file in which to save the key`: keep the default name, `~/.ssh/id_rsa`.
     * `Enter passphrase` and `Enter same passphrase again`: leave it empty, because Jenkins runs alone and nobody is there to type it.

     > **Fact:** This time we do **not** give the key a name and we do **not** create a `~/.ssh/config` file. `ssh` always tries the **default** names (like `~/.ssh/id_rsa`) by itself, and the user `jenkins` has only this one key, so there is nothing to choose. In step 4 your key had its **own** name (`github`), so `ssh` could not find it without the config file.
   * Print the **public** key:
     ```bash
     cat ~/.ssh/id_rsa.pub
     ```
   * Add it to your GitHub account as a **second** SSH key, in the same place as yours. Go to [*Settings > SSH and GPG keys*](https://github.com/settings/keys), click *New SSH key*, give it a title like `jenkins`, paste the key and click *Add SSH key*.
   * Test it and answer `yes`. **Do not** skip this step, even if you tested your own key, because Jenkins must also know GitHub as a host:
     ```bash
     ssh -T git@github.com
     ```
     > **Troubleshooting:** If you see `Host key verification failed`, you did not answer the question. Run the command again and type the whole word `yes`, not only `Enter`.
   * Print the **private** key and add it to Jenkins in *Settings/Manage Jenkins > Credentials*. Choose the kind *SSH Username with private key*, with ID `github-ssh` and username `git`.
     ```bash
     cat ~/.ssh/id_rsa
     ```
     > **Troubleshooting:** If you cannot find where to add it, follow this path: *Settings/Manage Jenkins > Credentials*, click *System*, then *Global credentials (unrestricted)*, then *Add Credentials*. In *Private Key* choose *Enter directly* and paste the **whole** key, together with the lines `-----BEGIN` and `-----END`.

6. **Access Token:** You need a token to push Docker images, because SSH keys only work for git.
   * **GitHub Container Registry (`ghcr.io`):** This is the registry we use in this exercise. Create a GitHub [personal access token (classic)](https://github.com/settings/tokens) with the `write:packages` scope.
   * **Docker Hub:** If you prefer Docker Hub, create a [Docker Hub access token](https://docs.docker.com/security/access-tokens/) with *Read & Write* permissions instead.
   * Save the token in a file named `.ghcr_token` in the root of the repository. Git and Docker already ignore this file (see `.gitignore` and `.dockerignore`), so **do not** rename it.
   * Log in to the registry **where Jenkins runs**, using the following command (for Docker Hub, remove `ghcr.io` and use your Docker Hub username). You should see `Login Succeeded`.
     ```bash
     cat .ghcr_token | docker login ghcr.io -u <your-github-username> --password-stdin
     ```
     > **Docker:** If Jenkins runs in a container, its Docker is *not* the one on your computer, so run the **same** command inside the container. First open a `bash` shell in it:
     > ```bash
     > docker exec -it -u jenkins jenkins bash
     > ```
     > Your `.ghcr_token` is on your computer, *not* in the container, so create it again in the folder where the shell opens, and then run the command. To leave the shell, type `exit`.

---

## Exercises

### Connecting a Repository

1. **Connect the Repository:**
   * Create a new *Pipeline* job in Jenkins.
   * Configure the job to read the pipeline from your repository, *not* from the text box ( Hint: `Pipeline script from SCM` ).
   * Connect it to your fork using the credentials you created and the **SSH** URL of your fork. You can find the URL on GitHub, in *Code > SSH*.
     > **Troubleshooting:** If you see a red error under the URL, check the following:
     > * Is the **public** key in GitHub and the **private** key in the Jenkins credentials?
     > * Did you save the job and refresh the page?
     > * Did you restart Jenkins?
     > * Can Jenkins connect to GitHub using SSH? Open a terminal as the user `jenkins` **where Jenkins runs** and run `ssh -T git@github.com` ( Hint: see step 5 of the Prerequisites ).
   * Jenkins looks for the `master` branch by default. Change it to the branch of your fork.
   * **Notice** the *Script Path* field. Jenkins will look for a file named `Jenkinsfile` in the **root** of your repository, and you will create it in the next exercise.

### Writing the Jenkinsfile

2. **The Structure:** Create a file named `Jenkinsfile` in the **root** of your repository and build it step by step, **without** copy paste. For each step: read it, write it in your editor *without* looking, then come back and check.
   * `pipeline` is the outer block. Everything goes inside it:
     ```groovy
     pipeline {
     }
     ```
   * `agent` tells Jenkins **where** to run. Use `any` for any available machine:
     ```groovy
     pipeline {
         agent any
     }
     ```
     > **Fact:** A pipeline cannot run without an `agent`. You can write `agent none`, but then every stage needs its **own** `agent`.
   * `stages` contains all the work of the pipeline:
     ```groovy
     pipeline {
         agent any
         stages {
         }
     }
     ```
   * `stage` is **one** part of the work. Its name goes inside the parentheses:
     ```groovy
     pipeline {
         agent any
         stages {
             stage('Hello') {
             }
         }
     }
     ```
   * `steps` contains the commands of the stage. Use `echo` to print a message:
     ```groovy
     pipeline {
         agent any
         stages {
             stage('Hello') {
                 steps {
                     echo 'Hello from Jenkins'
                 }
             }
         }
     }
     ```
   * Now add a **second** stage on your own. Name it `Build` and print a different message.

### Building the Project

3. **Build the Project:** Before you automate something, do it **by hand** first.
   * Build and run the application on your computer. You need [Java 21](https://adoptium.net/) or higher:
     ```bash
     ./mvnw clean package
     ```
     ```bash
     java -jar target/demo-0.0.1-SNAPSHOT.jar
     ```
   * Open `http://localhost:8080/todos` and try it. If port `8080` is already in use (probably by Jenkins), add `--server.port=8082` to the second command and open that port instead.
   * Stop the application with `Ctrl+C`. Which of the two commands **builds** the project? This is the one Jenkins needs.
   * To run a terminal command in a pipeline use `sh`, for example:
     ```groovy
     steps {
         sh 'ls -la'
     }
     ```
   * In your `Build` stage, replace the `echo` with the command that builds the project.
   * Commit, push and run your job with *Build Now*. You should see `BUILD SUCCESS` in the *Console Output*.
     > **Fact:** Jenkins downloads your repository before the first stage, so you do not need to clone it in your pipeline.

### Building the Image

4. **Write the Dockerfile:** Your pipeline creates a `.jar` file. Now put it inside a Docker image, **by hand** first.
   * Create a file named `Dockerfile` in the **root** of your repository and write **one** line for each instruction ( Hint: [Dockerfile reference](https://docs.docker.com/reference/dockerfile/) ):
     * `FROM`: start from the image `eclipse-temurin:21-jre`, which has Java.
     * `WORKDIR`: work inside the folder `/app`.
     * `COPY`: copy the `.jar` from `target/` and name it `app.jar`.
     * `EXPOSE`: the port of the application.
     * `CMD`: the command that runs the application. You used it in the previous exercise.
   * Build the image. Docker accepts **only lowercase** image names. GitHub usernames are *not* case sensitive, so write yours in lowercase (`JohnDoe` becomes `johndoe`):
     ```bash
     docker build -t ghcr.io/<your-lowercase-github-username>/jenkins-basics-devops .
     ```
     > **Fact:** The `.` at the end is the folder where Docker finds your `Dockerfile` and the files you `COPY`.
   * Run it and open `http://localhost:8082/todos`. Stop it with `Ctrl+C`:
     ```bash
     docker run --rm -p 8082:8080 ghcr.io/<your-lowercase-github-username>/jenkins-basics-devops
     ```

5. **Build the Image in Jenkins:** Add a **new** stage named `Image` that builds your image.
   * Think about **where** it should go. The `.jar` must already exist.
   * Commit, push and run your job. You should see your image when you run `docker images` where Jenkins runs (**Docker:** `docker exec jenkins docker images`).
     > **Troubleshooting:** If you see `docker: not found` or `permission denied`, check step 3 of the Prerequisites.

### Running Automatically

6. **Run the Pipeline Automatically:** Until now you click *Build Now* after every push. Let Jenkins start on its own.
   * A trigger tells Jenkins **when** to start your pipeline. Triggers go inside a `triggers` block, between `agent` and `stages`:
     ```groovy
     pipeline {
         agent any
         triggers {
         }
         stages {
             ...
         }
     }
     ```
   * Can GitHub reach your Jenkins from the internet? If you open Jenkins at `localhost`, for example in a container on your computer, the answer is **no**. Follow **only** one of the two:

   **No: Polling.** Jenkins asks GitHub for new commits on a schedule.
   * Use `pollSCM` and write the schedule inside the quotes. This one checks every day at 09:00:
     ```groovy
     triggers {
         pollSCM('0 9 * * *')
     }
     ```
   * The schedule is a **cron** expression. It always has five fields, with a space between them:
     ```
     minute  hour  day-of-month  month  day-of-week
     ```
   * These are the values each field accepts:
     ```
     0 9 * * *
     | | | | |
     | | | | +-- day of the week (0-7, Sunday is 0 or 7)
     | | | +---- month (1-12)
     | | +------ day of the month (1-31)
     | +-------- hour (0-23)
     +---------- minute (0-59)
     ```
   * `*` means **every** and `*/n` means **every n**. Read these examples and make sure you understand them:
     ```
     * * * * *       every minute
     0 * * * *       every hour, at minute 0
     0 9 * * 1       every Monday at 09:00
     */30 * * * *    every 30 minutes
     ```
   * Now write your own schedule that checks **every 5 minutes** ( Hint: [cron syntax](https://www.jenkins.io/doc/book/pipeline/syntax/#cron-syntax) ).
   * **Check** that your `*/n` is in the **first** field, the minutes. In the second field it means hours, and Jenkins will *not* show an error.
     > **Fact:** Jenkins *checks* on every scheduled time, but it starts a build **only** if there are new commits.
     >
     > **Fact:** Jenkins may suggest `H` instead of `*`, for example `H/30 * * * *`. It is still every 30 minutes, but Jenkins picks the starting minute, so that all jobs do not run together.

   **Yes: Webhook.** GitHub tells Jenkins about every push, so you do not need a schedule.
   * Use `githubPush`, with empty parentheses:
     ```groovy
     triggers {
         githubPush()
     }
     ```
   * Tell GitHub where your Jenkins is. In your fork, go to *Settings > Webhooks > Add webhook* and fill in the form:
     * *Payload URL*: the address of your Jenkins and `/github-webhook/`. **Do not** forget the last `/`:
       ```
       http://<your-jenkins-address>/github-webhook/
       ```
     * *Content type*: `application/json`
     * *Which events*: `Just the push event`

   **Test it.** From here on, the steps are the **same** for both.
   * Commit, push and click *Build Now* **one last time**.
     > **Fact:** Jenkins learns about the trigger only when it runs the `Jenkinsfile` that contains it.
   * Open *Configure* in your job. *Poll SCM* (Polling) or *GitHub hook trigger for GITScm polling* (Webhook) should now be checked. If it is not, Jenkins does not know about your trigger yet.
   * Make a small change, commit and push, **without** clicking *Build Now*. With Polling, wait up to 5 minutes.
   * To debug Polling faster, change your schedule from every 5 minutes to every **2** minutes. Commit, push and click *Build Now*, so Jenkins learns the new schedule. Change it back when you finish.
   * The *Console Output* of the new build should start with `Started by an SCM change` (Polling) or `Started by GitHub push` (Webhook).
     > **Troubleshooting:** If nothing happens, check the *Git Polling Log* of your job (Polling) or the *Recent Deliveries* of your webhook in GitHub (Webhook).

### Using Variables

7. **Use Variables:** The name of your image is written by hand, and every build replaces the image of the previous one. Fix both with variables.
   * Create your **own** variables in an `environment` block, between `agent` and `stages`:
     ```groovy
     environment {
         NAME = 'Jenkins'
     }
     ```
   * Use a variable in a command with `$` and its name:
     ```groovy
     sh 'echo "Hello $NAME"'
     ```
   * Jenkins also has **ready** variables that you do not need to create. `BUILD_NUMBER` is the number of the current build:
     ```groovy
     sh 'echo "Hello $NAME, this is build $BUILD_NUMBER"'
     ```
   * Try them in your `Hello` stage and find the message in the *Console Output*.
   * Now create a variable named `IMAGE` with the full name of your image, and use it in your `Image` stage.
   * A **tag** is the version of an image and goes after the name, with a `:` between them. Without a tag, Docker uses `latest`:
     ```bash
     docker build -t <image-name>:<tag> .
     ```
   * Use the build number as the tag of your image.
   * Run your job **twice** and check your images. You should see one tag for each build:
     ```bash
     docker images
     ```
     > **Docker:** Run it inside Jenkins: `docker exec jenkins docker images`.
   * The build number does not tell you **which code** is inside the image. Jenkins also has a ready variable for the **git commit**. Find its name ( Hint: open `http://<your-jenkins-address>/env-vars.html` ).
   * In your `Image` stage, **replace** the build number with the git commit. You will use this tag in the next exercise too.
   * Run your job and compare the new tag with your last commit:
     ```bash
     git log -1
     ```

### Pushing the Image

8. **Push the Image:** `docker build` creates the image only in your local Docker. Push it to `ghcr.io`, **by hand** first.
   * Add this line to your `Dockerfile`, after `FROM`. It connects the image to your fork, so you can see it there:
     ```dockerfile
     LABEL org.opencontainers.image.source=https://github.com/<your-github-username>/<your-fork>
     ```
   * Build the image again with the tag `test` and push it, **where Jenkins runs**, because this is where you logged in ( Hint: see step 6 of the Prerequisites ):
     * **Local:** Run the commands below in the root of your repository.
     * **Docker:** Commit, push and run your job first, so that Jenkins has your new `Dockerfile` and the `.jar`. Then open a terminal inside the container and go to the folder of your job, where Jenkins downloaded your repository:
       ```bash
       docker exec -it -u jenkins jenkins bash
       ```
       ```bash
       cd /var/jenkins_home/workspace/<your-job-name>
       ```
     ```bash
     docker build -t ghcr.io/<your-lowercase-github-username>/jenkins-basics-devops:test .
     ```
     ```bash
     docker push ghcr.io/<your-lowercase-github-username>/jenkins-basics-devops:test
     ```
     **Docker:** To leave the shell of the container, type `exit`.
   * Open your GitHub profile and go to *Packages*. You should see your image there and in the page of your fork.
     > **Fact:** A new package is **private**. Only you can see it, until you change it in *Package settings*.
   * Jenkins must log in too, so it needs your token. **Never** write a token in your `Jenkinsfile`, because everyone who can see your repository can read it.
   * Add the token to Jenkins in *Settings/Manage Jenkins > Credentials*. Choose the kind *Username with password*, with ID `ghcr-token`, your GitHub username and the **token** as the password.
   * To read credentials in a pipeline, use `credentials` with their ID:
     ```groovy
     environment {
         LOGIN = credentials('my-credentials')
     }
     ```
   * Jenkins then creates two more variables for you, one for the username and one for the password:
     ```groovy
     sh 'echo "The user is $LOGIN_USR"'
     sh 'echo "The password is $LOGIN_PSW"'
     ```
     > **Fact:** Jenkins hides the password in the *Console Output* and prints `****`.
   * Now create a variable named `GHCR` that reads **your** credentials.
   * Add a **new** stage named `Push`, after `Image`, with two commands:
     * **Log in** to `ghcr.io`. Use the command from step 6 of the Prerequisites, but Jenkins does *not* have the file `.ghcr_token`. The username and the token must come **only** from your `GHCR` credentials, never as text in the `Jenkinsfile` ( Hint: `cat` prints a file, `echo` prints a variable ).
     * **Push** the image, with the same name and tag as in your `Image` stage. The tag must be the **git commit**, *not* the build number ( Hint: see the end of exercise 7 ).
   * Use **single** quotes in `sh` when you have a password. With double quotes, Jenkins writes the password inside the command and this is *not* safe.
   * Commit and push. Jenkins should start on its own, and you should see `Login Succeeded` in the *Console Output*.
     > **Troubleshooting:** If you see `denied` or `unauthorized`, check the following:
     > * Is your token **classic**, with the `write:packages` scope? Has it expired?
     > * Is the ID in your `Jenkinsfile` the same as the ID in the Jenkins credentials?
     > * Is your username in the name of the image correct?
   * Open your package in GitHub and find the new tag. It should be the same as your last commit.
