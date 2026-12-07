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

        DEPLOY_HOST = '23.98.34.193'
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

        stage('Deploy to Azure VM') {
            steps {
                withCredentials([
                    sshUserPrivateKey(
                        credentialsId: 'azure-vm-ssh',
                        keyFileVariable: 'SSH_KEY',
                        usernameVariable: 'SSH_USER'
                    )
                ]) {
                    sh '''
                        set -e

                        echo "Deploying commit: $COMMIT_TAG"

                        ssh -i "$SSH_KEY" \
                            -o StrictHostKeyChecking=accept-new \
                            "$SSH_USER@$DEPLOY_HOST" \
                            "cd ~/Ceylon---Estates/infra && \
                            IMAGE_TAG='$COMMIT_TAG' docker compose -f compose.prod.yaml pull && \
                            IMAGE_TAG='$COMMIT_TAG' docker compose -f compose.prod.yaml up -d"

                        echo "Waiting for backend health check..."

                        ssh -i "$SSH_KEY" \
                            -o StrictHostKeyChecking=accept-new \
                            "$SSH_USER@$DEPLOY_HOST" \
                            'bash -s' <<'REMOTE'
                        cd ~/Ceylon---Estates/infra

                        i=1

                        while [ "$i" -le 18 ]; do
                            if docker compose -f compose.prod.yaml ps backend | grep -q healthy; then
                                echo "Backend is healthy"
                                exit 0
                            fi

                            echo "Waiting for backend... attempt $i/18"
                            sleep 5
                            i=$((i + 1))
                        done

                        echo "Backend health check failed"
                        docker compose -f compose.prod.yaml ps
                        exit 1
REMOTE

                        echo "Checking frontend availability..."

                        ssh -i "$SSH_KEY" \
                            -o StrictHostKeyChecking=accept-new \
                            "$SSH_USER@$DEPLOY_HOST" \
                            'curl -fsS http://localhost/ >/dev/null'

                        echo "SUCCESS: Ceylon Estates deployed to Azure VM!"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: CI/CD pipeline completed. Application deployed to Azure VM!'
        }

        failure {
            echo 'FAILED: Check the Jenkins stage logs for the error.'
        }

        always {
            echo 'Ceylon Estates CI/CD pipeline finished.'
        }
    }
}
