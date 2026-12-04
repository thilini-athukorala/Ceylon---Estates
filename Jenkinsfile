pipeline {
    agent { label 'rootless-docker' }

    options {
        timestamps()
    }

    stages {
        stage('Checkout Code') {
            steps {
                checkout scm
            }
        }

        stage('Verify Rootless Docker') {
            steps {
                sh '''
                    whoami
                    docker context show
                    docker info | grep -i rootless
                '''
            }
        }

        stage('Verify Azure and ACR Access') {
            steps {
                withCredentials([
                    file(
                        credentialsId: 'azure-service-principal',
                        variable: 'AZURE_CREDENTIAL_FILE'
                    )
                ]) {
                    sh '''
                        set +x
                        set -eu
                        umask 077

                       export AZURE_CONFIG_DIR=$(mktemp -d)
                       export DOCKER_CONFIG=$(mktemp -d)
                       export DOCKER_HOST=unix:///run/user/1001/docker.sock

                        cleanup() {
                            az logout >/dev/null 2>&1 || true
                            rm -rf "$AZURE_CONFIG_DIR" "$DOCKER_CONFIG"
                        }
                        trap cleanup EXIT

                        APP_ID=$(jq -r '.appId' "$AZURE_CREDENTIAL_FILE")
                        PASSWORD=$(jq -r '.password' "$AZURE_CREDENTIAL_FILE")
                        TENANT=$(jq -r '.tenant' "$AZURE_CREDENTIAL_FILE")

                        az login \
                            --service-principal \
                            --username "$APP_ID" \
                            --password "$PASSWORD" \
                            --tenant "$TENANT" \
                            --output none

                        unset PASSWORD

                        az account set \
                            --subscription da9602c0-403f-4a9f-b97f-0aa2c13c573b

                        echo "Azure authentication successful."

                        az acr show \
                            --name ceylonestatesacr1203 \
                            --resource-group rg-ceylon-estates \
                            --query loginServer \
                            --output tsv

                        az acr login --name ceylonestatesacr1203

                        echo "Azure and ACR access verified successfully."
                    '''
                }
            }
        }

        stage('Backend API Tests') {
            steps {
                sh '''
                    docker run --rm \
                        -v "$PWD/backend:/app" \
                        -w /app \
                        node:22-alpine \
                        sh -c "npm ci && node --test tests/*.test.js"
                '''
            }
        }

        stage('Frontend Tests') {
            steps {
                sh '''
                    docker run --rm \
                        -v "$PWD/frontend:/source:ro" \
                        -w /tmp \
                        -e HOME=/tmp \
                        -e npm_config_cache=/tmp/.npm \
                        node:22-alpine \
                        sh -c '
                            mkdir -p /tmp/frontend &&
                            tar -C /source --exclude=node_modules --exclude=dist --exclude=.git -cf - . | tar -C /tmp/frontend -xf - &&
                            cd /tmp/frontend &&
                            npm ci &&
                            npm test
                        '
                '''
            }
        }

        stage('Build Frontend Image') {
            steps {
                sh '''
                    docker build \
                        -t ceylon-estates-frontend:ci \
                        ./frontend
                '''
            }
        }

        stage('Build Backend Image') {
            steps {
                sh '''
                    docker build \
                        -t ceylon-estates-backend:ci \
                        ./backend
                '''
            }
        }

        stage('Tag Commit Images') {
            steps {
                sh '''
                    COMMIT_TAG="$(git rev-parse --short=12 HEAD)"
                    docker tag ceylon-estates-frontend:ci "ceylon-estates-frontend:${COMMIT_TAG}"
                    docker tag ceylon-estates-backend:ci "ceylon-estates-backend:${COMMIT_TAG}"
                    printf 'Built immutable local image tags for commit %s\n' "$COMMIT_TAG"
                '''
            }
        }
    }

    post {
        success {
            echo 'Ceylon Estates CI pipeline completed successfully!'
        }

        failure {
            echo 'Ceylon Estates CI pipeline failed!'
        }
    }
}
