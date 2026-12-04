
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
                    -u "$DOCKERHUB_USERNAME" \
                    --password-stdin

                docker tag "$IMAGE_FRONTEND:$COMMIT_TAG" \
                    "$DOCKERHUB_USERNAME/$IMAGE_FRONTEND:$COMMIT_TAG"

                docker tag "$IMAGE_BACKEND:$COMMIT_TAG" \
                    "$DOCKERHUB_USERNAME/$IMAGE_BACKEND:$COMMIT_TAG"

                docker push \
                    "$DOCKERHUB_USERNAME/$IMAGE_FRONTEND:$COMMIT_TAG"

                docker push \
                    "$DOCKERHUB_USERNAME/$IMAGE_BACKEND:$COMMIT_TAG"

                docker logout
            '''
        }
    }
}

// =========================
// TERRAFORM
// =========================

stage('Terraform Initialize') {
    steps {
        withCredentials([
            string(credentialsId: 'azure-client-id', variable: 'ARM_CLIENT_ID'),
            string(credentialsId: 'azure-client-secret', variable: 'ARM_CLIENT_SECRET'),
            string(credentialsId: 'azure-tenant-id', variable: 'ARM_TENANT_ID'),
            string(credentialsId: 'azure-subscription-id', variable: 'ARM_SUBSCRIPTION_ID')
        ]) {
            sh '''
                terraform -chdir="$TERRAFORM_DIR" init -input=false
                terraform -chdir="$TERRAFORM_DIR" validate
            '''
        }
    }
}

stage('Terraform Provision Azure') {
    steps {
        withCredentials([
            string(credentialsId: 'azure-client-id', variable: 'ARM_CLIENT_ID'),
            string(credentialsId: 'azure-client-secret', variable: 'ARM_CLIENT_SECRET'),
            string(credentialsId: 'azure-tenant-id', variable: 'ARM_TENANT_ID'),
            string(credentialsId: 'azure-subscription-id', variable: 'ARM_SUBSCRIPTION_ID'),
            string(credentialsId: 'azure-vm-public-key', variable: 'TF_VAR_admin_ssh_public_key'),
            string(credentialsId: 'azure-admin-cidr', variable: 'TF_VAR_admin_cidr')
        ]) {
            sh '''
                terraform -chdir="$TERRAFORM_DIR" apply \
                    -auto-approve \
                    -input=false

                VM_IP=$(terraform -chdir="$TERRAFORM_DIR" output -raw public_ip)

                mkdir -p "$ANSIBLE_DIR"

                printf '[azure_vm]\\nceylon-estates ansible_host=%s ansible_user=ceylonadmin\\n' \
                    "$VM_IP" > "$ANSIBLE_DIR/inventory.ini"

                echo "Azure VM created: $VM_IP"
            '''
        }
    }
}

// =========================
// ANSIBLE DEPLOYMENT
// =========================

stage('Deploy Using Ansible') {
    steps {
        withCredentials([
            usernamePassword(
                credentialsId: 'dockerhub-creds',
                usernameVariable: 'DOCKERHUB_USERNAME',
                passwordVariable: 'DOCKERHUB_TOKEN'
            ),
            sshUserPrivateKey(
                credentialsId: 'azure-vm-ssh',
                keyFileVariable: 'SSH_KEY'
            )
        ]) {
            sh '''
                set +x

                ansible-playbook \
                    -i "$ANSIBLE_DIR/inventory.ini" \
                    "$ANSIBLE_DIR/playbook.yml" \
                    --private-key "$SSH_KEY" \
                    -u ceylonadmin
            '''
        }
    }
}

// =========================
// DEPLOYMENT VERIFICATION
// =========================

stage('Verify Azure Deployment') {
    steps {
        sh '''
            VM_IP=$(terraform -chdir="$TERRAFORM_DIR" output -raw public_ip)

            echo "Application URL:"
            echo "http://$VM_IP"

            curl --fail --retry 10 --retry-delay 5 \
                --retry-connrefused \
                "http://$VM_IP/"
        '''
    }
}

post {
    success {
        echo 'Ceylon Estates CI/CD deployment completed successfully!'
    }

    failure {
        echo 'Ceylon Estates CI/CD pipeline failed!'
    }

    always {
        echo 'Pipeline execution finished.'
    }
}
