pipeline {
    agent {
        label 'rootless-docker'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        DOCKER_HOST = 'unix:///run/user/1001/docker.sock'

        BACKEND_IMAGE = 'chethiyakaushal/ceylon-estates-backend'
        FRONTEND_IMAGE = 'chethiyakaushal/ceylon-estates-frontend'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    env.COMMIT_TAG = sh(
                        script: 'git rev-parse --short=7 HEAD',
                        returnStdout: true
                    ).trim()
                }

                echo "Building commit: ${env.COMMIT_TAG}"
            }
        }

        stage('Verify Docker') {
            steps {
                sh '''
                    docker version
                    docker info
                '''
            }
        }

        stage('Backend Tests') {
            steps {
                sh '''
                    docker run --rm \
                        -v "$WORKSPACE/backend:/app" \
                        -w /app \
                        node:22-alpine \
                        sh -lc 'npm ci && node --test tests/*.test.js'
                '''
            }
        }

        stage('Frontend Tests and Build') {
            steps {
                sh '''
                    docker run --rm \
                        -v "$WORKSPACE/frontend:/app" \
                        -w /app \
                        node:22-alpine \
                        sh -lc 'npm ci && npm test && npm run build'
                '''
            }
        }

        stage('Build Docker Images') {
            steps {
                sh '''
                    docker build --pull \
                        -t "$BACKEND_IMAGE:$COMMIT_TAG" \
                        -t "$BACKEND_IMAGE:latest" \
                        ./backend

                    docker build --pull \
                        -t "$FRONTEND_IMAGE:$COMMIT_TAG" \
                        -t "$FRONTEND_IMAGE:latest" \
                        ./frontend

                    docker images
                '''
            }
        }

        stage('Push Images to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKERHUB_USERNAME',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x

                        echo "$DOCKERHUB_TOKEN" | docker login \
                            --username "$DOCKERHUB_USERNAME" \
                            --password-stdin

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        docker push "$BACKEND_IMAGE:$COMMIT_TAG"
                        docker push "$BACKEND_IMAGE:latest"

                        docker push "$FRONTEND_IMAGE:$COMMIT_TAG"
                        docker push "$FRONTEND_IMAGE:latest"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: Both Ceylon Estates images were pushed to Docker Hub!'
        }

        failure {
            echo 'FAILED: Check the Jenkins stage logs for the error.'
        }

        always {
            echo 'Ceylon Estates CI pipeline finished.'
        }
    }
}
