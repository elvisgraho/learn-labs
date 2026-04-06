# Exercise 3: Partner mTLS Key Access Failure

## Story

On `busybox`, an internal status probe called `partner-check` is supposed to validate connectivity to a partner endpoint before a nightly batch runs. Operations only sees:

```text
fatal: partner status check failed
```

The backend team insists their service is healthy and still listening on the documented port. You need to separate transport reachability, TLS policy, and local credential handling instead of treating "TLS failed" as one bucket.

## Assignment

- determine how far the client gets: TCP, TLS server auth, client cert request, or application response
- prove whether the failure is caused by the backend or by local access to credential material
- identify the exact file access or permission condition blocking client authentication
- restore function with the smallest credible local fix
- verify success without weakening TLS expectations

## Initial access

On `busybox`:

```bash
/opt/trouble-lab/bin/partner-check
cat /opt/trouble-lab/exercises/03-mtls/service-note.txt
sudo tcpdump -ni any host 192.168.56.20 and tcp
strace -f -s 256 -o /tmp/partner-check.strace /opt/trouble-lab/bin/partner-check
```

Useful follow-up:

```bash
openssl s_client -connect backend:9443 -CAfile /opt/trouble-lab/pki/ca.crt -quiet
grep -n 'client.key\|EACCES\|ENOENT\|openat' /tmp/partner-check.strace
ls -l /opt/trouble-lab/pki
```

## Deliverable standard

- Is the service reachable at the documented address and port?
- Does the server present a valid certificate chain and request a client certificate?
- Which local key path does the probe attempt to use?
- Which syscall proves the actual failure mode?
- Why is this not a backend outage?
- What fix restores function without broadening file permissions more than necessary?

Use local evidence, not guessing:

- compare the discovered runtime configuration with `/opt/trouble-lab/exercises/03-mtls/service-note.txt`
- confirm the documented service port with `openssl s_client`
- use `strace` to see whether the process can open its configured key file

## Scope

The scenario depends on the probe's runtime configuration and the local client key material. If you need the config path, derive it from the process and its trace output rather than from this exercise text.

The key material still lives under:

```text
/opt/trouble-lab/pki/client.key
```

After correcting the local issue, rerun:

```bash
/opt/trouble-lab/bin/partner-check
```

## Success criteria

- the probe returns a healthy response
- you can prove the backend was reachable before the fix
- you can point to the exact local condition that prevented mTLS from working
