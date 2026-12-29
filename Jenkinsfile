// Every branch and pull request: test and build the image.
// Only main: also push the image, deploy it and check it.
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15'))
    }

    environment {
        IMAGE = 'docker.io/baatrox/cinevision-eureka-server'
    }

    stages {
        stage('Test') {
            steps {
                // First stage of the Dockerfile: compiles and runs the tests
                sh 'docker build --target build -f eureka-server/Dockerfile .'
            }
        }

        stage('Build image') {
            steps {
                // GIT_COMMIT is set by Jenkins: we always know which code runs
                sh 'docker build -f eureka-server/Dockerfile -t "$IMAGE:$GIT_COMMIT" .'
            }
        }

        stage('Push image') {
            when { branch 'main' }
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                        usernameVariable: 'HUB_USER', passwordVariable: 'HUB_TOKEN')]) {
                    // Log in with a temporary folder, so the token is not kept
                    sh '''
                        export DOCKER_CONFIG="$(mktemp -d)"
                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT
                        echo "$HUB_TOKEN" | docker login -u "$HUB_USER" --password-stdin
                        docker push "$IMAGE:$GIT_COMMIT"
                    '''
                }
            }
        }

        stage('Deploy') {
            when { branch 'main' }
            steps {
                withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                    sh '''
                        kubectl apply -f k8s/namespace.yaml
                        sed "s|IMAGE_TAG|$GIT_COMMIT|" k8s/eureka-server.yaml | kubectl apply -f -
                    '''
                }
            }
        }

        stage('Verify') {
            when { branch 'main' }
            steps {
                withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                    // 1. Wait until the new version is ready
                    sh 'kubectl -n cinevision rollout status deployment/eureka-server --timeout=180s'
                    // 2. Smoke test: it must answer, and must ask for a login (401)
                    sh '''
                        kubectl -n cinevision exec deployment/eureka-server -- \
                            wget -S -T 10 -O /dev/null http://eureka-server:8761/ 2>&1 | grep "401"
                    '''
                }
            }
            post {
                failure {
                    // The new version is bad: go back to the previous one
                    withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                        sh '''
                            kubectl -n cinevision get pods
                            kubectl -n cinevision rollout undo deployment/eureka-server
                            kubectl -n cinevision rollout status deployment/eureka-server --timeout=180s
                        '''
                    }
                }
            }
        }
    }
}
