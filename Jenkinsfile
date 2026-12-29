// Every branch and pull request: test and build the images.
// Only main: also push the images, deploy them and check them.
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15'))
    }

    environment {
        SERVICES = 'eureka-server movie-service api-gateway'
    }

    stages {
        stage('Test') {
            steps {
                // First stage of each Dockerfile: compiles and runs the tests
                sh '''
                    for folder in eureka-server movieService api-gateway; do
                        docker build --target build -f "$folder/Dockerfile" .
                    done
                '''
            }
        }

        stage('Build images') {
            steps {
                // docker-compose.yml lists the images. The tag is the Git
                // commit ID, so we always know which code runs.
                sh 'TAG="$GIT_COMMIT" docker compose build $SERVICES'
            }
        }

        stage('Push images') {
            when { branch 'main' }
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                        usernameVariable: 'HUB_USER', passwordVariable: 'HUB_TOKEN')]) {
                    // Log in with a temporary folder, so the token is not kept
                    sh '''
                        export DOCKER_CONFIG="$(mktemp -d)"
                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT
                        echo "$HUB_TOKEN" | docker login -u "$HUB_USER" --password-stdin
                        TAG="$GIT_COMMIT" docker compose push $SERVICES
                    '''
                }
            }
        }

        stage('Deploy') {
            when { branch 'main' }
            steps {
                withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                    sh '''
                        # Stop here if infra/create-secrets.sh was not run yet
                        kubectl -n cinevision get secret eureka-login database-login

                        kubectl apply -f k8s/namespace.yaml -f k8s/postgres.yaml
                        for service in $SERVICES; do
                            sed "s|IMAGE_TAG|$GIT_COMMIT|" "k8s/$service.yaml" | kubectl apply -f -
                        done
                    '''
                }
            }
        }

        stage('Verify') {
            when { branch 'main' }
            steps {
                withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                    // 1. Wait until every new version is ready
                    sh '''
                        for service in $SERVICES; do
                            kubectl -n cinevision rollout status "deployment/$service" --timeout=200s
                        done
                    '''
                    // 2. Smoke test: ask the gateway for the movies. This uses
                    //    every part: gateway, Eureka, movieService, PostgreSQL.
                    //    Services need a moment to find each other, so retry.
                    sh '''
                        for attempt in $(seq 24); do
                            if kubectl -n cinevision exec deployment/api-gateway -- \
                                wget -q -T 10 -O - http://api-gateway:8080/api/movie/movies/displayingMovies
                            then
                                exit 0
                            fi
                            sleep 5
                        done
                        exit 1
                    '''
                }
            }
            post {
                failure {
                    // Something is wrong: put all services back to the previous
                    // version. "|| true": a service deployed for the first time
                    // has no previous version, but the others must still go back.
                    withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                        sh '''
                            kubectl -n cinevision get pods
                            for service in $SERVICES; do
                                kubectl -n cinevision rollout undo "deployment/$service" || true
                            done
                            for service in $SERVICES; do
                                kubectl -n cinevision rollout status "deployment/$service" --timeout=200s || true
                            done
                        '''
                    }
                }
            }
        }
    }
}
