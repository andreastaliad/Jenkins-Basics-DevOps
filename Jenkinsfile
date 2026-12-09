pipeline {
    agent any
    triggers {
        githubPush()
    }
    environment {
        IMAGE = "ghcr.io/andreastaliad/jenkins-basics-devops:${BUILD_NUMBER}"
    }
    stages {
        stage('Build') {
            steps {
                sh './mvnw clean package'
            }
        }
        stage('docker build') {
            steps {
                sh 'docker build -t $IMAGE .'
            }
        }
        stage('docker run') {
            steps {
                sh 'docker run --rm -p 8082:8082 ghcr.io/andreastaliad/jenkins-basics-devops'
            }
        }
        
    }
}
