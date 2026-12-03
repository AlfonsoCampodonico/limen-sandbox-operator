# limen-sandbox-operator

A Kubernetes operator, written in [Limen](https://book.limen-lang.org), that
gives out temporary namespaces. For each `Sandbox` it keeps a namespace
`sandbox-NAME` with a `ResourceQuota` and a `LimitRange`, and deletes the
`Sandbox` when its time is up. Kubernetes then collects the namespace.

```yaml
apiVersion: limen.dev/v1
kind: Sandbox
metadata:
  name: hello
spec:
  ttlMinutes: 60
  cpu: "2"
  memory: 2Gi
```

A namespace the operator did not make is left alone, and the `Sandbox` says so
in its status.

## Try it

With [kind](https://kind.sigs.k8s.io):

```sh
kind create cluster
docker build -t limen-sandbox-operator:dev .
kind load docker-image limen-sandbox-operator:dev
kubectl apply -f deploy/crd.yaml -f deploy/operator.yaml
kubectl wait --for=condition=established crd/sandboxes.limen.dev
kubectl apply -f deploy/sample.yaml
kubectl get sandboxes
```

Elsewhere, push the image to a registry your cluster can pull from and set it
in `deploy/operator.yaml`.

## What it may do

The binary holds no authority of its own. The Deployment grants it the API
server's address, its service account directory, read-only, and two
environment variables; its ClusterRole cannot delete a namespace.

## Developing

Needs Limen 0.8.10 or later.

```sh
limen test main.lmn
```

The tests need neither a cluster nor a clock. The comment at the top of
`main.lmn` shows how to run it from outside a cluster.

## License

MIT or Apache-2.0, at your option.
