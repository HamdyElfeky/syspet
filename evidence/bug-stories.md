# Bug stories (at least 3 per team)

> Only **real** bugs that happened to us, with a **real screenshot** of the error.
> One section per story. Each member owns the section with their number, so four people can
> edit this file in different branches without merge conflicts. Do not edit someone else's section.
>
> Places where bugs like to hide in this project (use them as hints when debugging, do not
> copy them as stories unless they really happened to you):
> CPU% from a single `/proc/stat` reading · `bash` cannot compare decimals · `yes` loading only one
> core of a multi-core VM · `journalctl` showing nothing without the `adm` group · a half-written JSON
> read by the browser · the browser caching `latest.json` · the dashboard's own animations keeping the
> CPU above the sleep line · CSS `transform` replacing an SVG `transform` attribute · `ss` printing an
> extra "Netid" column with `-tu` · `sort`/`comm` locale order · Ctrl+C leaving `sleep` children alive.

---

## Story 1 - Member 1 (Amr)

**The error (screenshot):** `screenshots/bug1.png`

```
paste the exact error / wrong output here
```

**What we thought it was:**

**What it really was:**

**The fix (commit `<hash>`):**

**What we learned:**

---

## Story 2 - Member 2 (Hamdy)

**The error (screenshot):**

```

```

**What we thought it was:**

**What it really was:**

**The fix (commit `<hash>`):**

**What we learned:**

---

## Story 3 - Member 3 (Abdelrahman)

**The error (screenshot):**

```

```

**What we thought it was:**

**What it really was:**

**The fix (commit `<hash>`):**

**What we learned:**

---

## Story 4 - Member 4 (Mahmoud)

**The error (screenshot):** 

```text
su: Authentication failure
SysPet guard dog: LOGIN
2 failed login attempt(s): FAILED SU (to root)
```

**What we thought it was:**

At first, I thought the failed login might indicate a problem with the guard or the Linux authentication system.

**What it really was:**

The `su root` command failed because the root password was incorrect. This was an expected security event, and the SysPet guard successfully detected it and displayed a LOGIN alert on the dashboard.

**The fix (commit `<hash>`):**

No code fix was required. I continued running the experiments using my normal user account and verified that the guard detected the failed login correctly.

**What we learned:**

I learned that a security monitoring system should detect and report suspicious authentication attempts, even when they do not result in successful access. I also learned how to verify guard alerts through the terminal logs and the dashboard.
