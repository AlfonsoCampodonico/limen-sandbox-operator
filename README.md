# limen-sandbox-operator

A Kubernetes operator, written in [Limen](https://book.limen-lang.org), that
runs sandboxes: a pod, or nothing yet, in a temporary namespace of its own.

```yaml
apiVersion: limen.dev/v1
kind: Sandbox
metadata:
  name: hello
spec:
  ttlMinutes: 60
  cpu: "2"
  memory: 2Gi
  users: [ana@example.com]
  egress:
    - { cidr: 0.0.0.0/0, ports: [443] }
  pod:
    image: busybox:1.37
    command: [sh, -c, "echo hello; sleep 600"]
```

For each `Sandbox` it keeps a namespace `sandbox-NAME` with

- the `restricted` Pod Security Standard enforced;
- a `NetworkPolicy`: its pods reach each other, and nothing else unless
  `spec.egress` says so (which adds the cluster's DNS);
- a `ResourceQuota` and a `LimitRange`;
- a `RoleBinding` for `spec.users` and `spec.groups`
  ([deploy/user-role.yaml](deploy/user-role.yaml) is what they may do);
- the pod `sandbox`, when there is a `spec.pod`, made after all the others.

It deletes the `Sandbox` when its time is up, and Kubernetes then collects the
namespace. A namespace the operator did not make is left alone, and the
`Sandbox` says so in its status.

## The pod

It runs once, as user 65532 unless `spec.pod.runAsUser` says otherwise, with
no service account token. `status.phase` follows it, `status.exitCode` is how
it ended, and the `Ready` condition is true while it runs. Once it has ended
it stays, for its logs, until the time is up, and is not run again. If its
node is lost or it is deleted before that, it is made again. `spec.pod` cannot
be changed: make another `Sandbox`.

Its limits are `spec.containerCpu` and `spec.containerMemory`, 200m and 128Mi
unless set; `spec.cpu` and `spec.memory` are for the whole namespace.

Without `spec.pod` the sandbox is a namespace to deploy into, and its phase is
`Active`.

## Try it

In any cluster, such as one from [kind](https://kind.sigs.k8s.io):

```sh
kubectl apply -f deploy/crd.yaml -f deploy/user-role.yaml -f deploy/operator.yaml
kubectl wait --for=condition=established crd/sandboxes.limen.dev
kubectl apply -f deploy/sample.yaml
kubectl get sandboxes
kubectl -n sandbox-hello logs sandbox
```

The network is closed only if the cluster's network plugin enforces
`NetworkPolicy`; kind's and k3s's do.

The image is `ghcr.io/alfonsocampodonico/limen-sandbox-operator`, for amd64 and
arm64, published for each tag.

## What it may do

The binary holds no authority of its own. The Deployment grants it the API
server's address, its service account directory, read-only, and three
environment variables. Its ClusterRole cannot delete a namespace, and can give
people no role but `limen-sandbox-user`. RBAC cannot limit it to the
sandboxes' namespaces, though: it may make pods in any namespace, so treat its
service account, and the right to create a `Sandbox`, as an administrator's.

Two replicas run, and the one holding a Lease acts; the other takes over when
it stops.

## From v0.1.0

Apply all three manifests again. Sandboxes that exist get the closed network
and the `restricted` standard too: name what they connect to in `spec.egress`,
and pods that run as root are refused the next time they are made.

## Developing

Needs Limen 0.9.12 or later.

```sh
limen test main.lmn
```

`docker build -t limen-sandbox-operator:dev .` builds the image; set it in
`deploy/operator.yaml` to try it. The tests need neither a cluster nor a clock. The comment at the top of
`main.lmn` shows how to run it from outside a cluster.

`packages/k8s` is a copy of [limen-k8s](https://github.com/AlfonsoCampodonico/limen-k8s)
v0.3.0 with its fields made `pub`, which Limen 0.9.4 and later need. It goes
once a release of limen-k8s has that change.

## License

MIT or Apache-2.0, at your option.
