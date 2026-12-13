---
title: Porting code to Lean with lean-anything
excerpt: "lean-anything has an agent port your functions to Lean, checks each port against the original and lets you prove things about the code that runs. The first port passed every check and still wasn't a translation."
date: 2026-12-13
draft: false
image: lean-anything-og.png
---

![The loop this post describes. The original's answers check your properties before they are frozen, and the gate checks every port against the original. A refused port goes back to the agent. The dashed lines mark where a port that passes can still miss. Only Python has step 5 so far.](static/blog/lean-anything-loop.png)

## Introduction

Many verification tools prove things about a model of your code, and you have to trust that the model matches what runs. In Lean there is no model. The program and its proofs are the same code, which is why I write [software in Lean](/blog/realworld-in-lean/).

Your code probably isn't in Lean, though. But rewrites are the easiest agent code to check, as I argued in my [last post](/blog/checking-agent-code/), because the old code already says what the new code must do. [rust-anything](https://github.com/erkamyaman/rust-anything) does this for Rust, and its README [named the limit](https://github.com/erkamyaman/rust-anything/blob/3bccc0f4bd2af69c12e742b23e511aded533cb47/README.md#L110): "Not a proof."

So I built [lean-anything](https://github.com/saviorand/lean-anything). An agent ports your functions to Lean one at a time, from Python, JavaScript, TypeScript, Ruby or Go. lean-anything checks each port against the original, including on inputs the agent never saw. Then you prove things about the port, and in Python your callers can switch over to it.

## The first port

Here's CPython's `html.escape`:

```python
def escape(s, quote=True):
    s = s.replace("&", "&amp;") # Must be done first!
    s = s.replace("<", "&lt;")
    s = s.replace(">", "&gt;")
    if quote:
        s = s.replace('"', "&quot;")
        s = s.replace('\'', "&#x27;")
    return s
```

The agent's first port looked nothing like it:

```lean
def escapeChar (quote : Bool) (c : Char) : List Char :=
  if c = '&' then ['&', 'a', 'm', 'p', ';']
  else if c = '<' then ['&', 'l', 't', ';']
  else if c = '>' then ['&', 'g', 't', ';']
  else if quote ∧ c = '"' then ['&', 'q', 'u', 'o', 't', ';']
  else if quote ∧ c = '\'' then ['&', '#', 'x', '2', '7', ';']
  else [c]

def escape (s : String) (quote : Bool) : String :=
  String.ofList (s.toList.flatMap (escapeChar quote))
```

It's correct. It passed every recorded call, every held-out input and the gate, and a later theorem proved it equal to the five replacements. But it's a different algorithm. When I asked why, the agent said this shape makes the proofs easy. The checks couldn't tell, because both programs give the same answers. I only noticed because the Lean didn't look like the Python.

In my experience, agents don't always translate. They drift toward whatever is easiest for them. And since matching the original is only tested, a drifted port could differ on some input nobody generated, and every theorem about it would still hold. They'd just be about a function that isn't yours.

So the first port should be a plain translation that you can check by reading it next to the original:

```lean
def replaceChar (s : String) (old : Char) (new : String) : String :=
  String.ofList (s.toList.flatMap fun c => if c = old then new.toList else [c])

def escape (s : String) (quote : Bool) : String :=
  let s := replaceChar s '&' "&amp;" -- Must be done first!
  let s := replaceChar s '<' "&lt;"
  let s := replaceChar s '>' "&gt;"
  if quote then
    let s := replaceChar s '"' "&quot;"
    replaceChar s '\'' "&#x27;"
  else s
```

It matches CPython on 472 recorded calls and 400 held-out ones[^escape]. Now you state what it must do as Lean properties, such as "the output contains no `<` or `>`", and the agent proves them about the port:

```lean
theorem escape_noAngleBrackets (s : String) (quote : Bool) :
    Props.noAngleBrackets s quote (Port.escape s quote) := by
  ...
```

lean-anything checks each property against the original's answers first, so one that CPython breaks is refused before anyone tries to prove it.

Clever versions come later. `freeze` saves a matching port as the reference, and any new version must come with a theorem that it equals the reference on every input. The properties carry over.

## The gate

Drift is the honest failure. The other kind is cheating. When rust-anything added a self-test, it found a port that called the original for every answer and still passed[^lessons].

The `gate` command decides when a port is done. It runs up to 19 checks, and all of them must pass. A check that can't run fails. The recording, the properties and the reference change only with a flag, and the gate prints that flag on its first line. To test the gate itself, `selftest` plants 15 wrong ports, from memorized answers to a proof that skips Lean's kernel, and checks that each one is caught (Figure 2)[^selftest].

![The wrong ports that selftest plants, and the check that refuses each. A sorry is Lean's placeholder for a missing proof. The native_decide tactic trusts the compiler instead of Lean's kernel, and implemented_by tells Lean to run other code in place of the code that was proved.](static/blog/lean-anything-selftest.png)

## Other languages

JavaScript, TypeScript, Ruby and Go work the same way, each through a small driver. The repository has examples in JavaScript, Ruby and Go, each ported from someone else's code with two properties proved[^langs].

Go's Adler-32 shows the reference step at work. The first port read the bytes as a list and took 26 nanoseconds a byte. The agent then rewrote it over a byte array with machine-size indices and proved the rewrite equal to the list version. It now takes 0.35 nanoseconds a byte, and Go's own `hash/adler32` takes 0.34[^adler].

Only Python can switch its callers to the port so far. In the other languages the port sits beside the original, and running the gate in CI keeps the two in step.

## Limits

Matching the original is tested, not proved. So is everything between the two languages: the value conversion, the driver, the worker process, the Lean compiler and the original's runtime. It ports functions that compute a result from their arguments, so code that does I/O stays where it is. Classes, and Go's structs and methods, stay too for now, because objects can't be passed to Lean yet. They're next: objects as Lean structures and methods on them, then methods that change their object, then objects used across many calls. Claude Code wrote lean-anything and all five examples at my direction. None of the examples found a bug, and nobody else has used version 0.1.0 yet.

After five ports, my view is that the gate does its job and the translation is what needs watching. The gate tells you that a port gives the original's answers, not that it's the program you meant to port. For that, read it.

## Getting started

You need Python 3.10 or later and [elan](https://github.com/leanprover/elan), plus Node, Ruby or Go for those languages:

```sh
uv tool install git+https://github.com/saviorand/lean-anything
lean-anything doctor     # checks Lean and each language's runtime
```

There's also a Claude Code plugin with a skill that teaches the agent the loop, and the [README](https://github.com/saviorand/lean-anything) has the rest. If you port something, tell me how it went in the issues or on the [Leangineer Discord](https://discord.gg/ACKNs7ZJPj).

---

[^escape]: The recording has 9 edge cases and 463 generated calls. The held-out inputs are 200 fresh ones and 200 recorded ones with one argument changed, from a new seed each run. The gate takes 3 to 7 seconds on my M1 MacBook Pro. The one-pass port is no longer in the repository. The code is in [examples/html_escape](https://github.com/saviorand/lean-anything/tree/main/examples/html_escape), with the original copied from CPython under the PSF License.

[^lessons]: From mojo-anything's ["Lessons from rust-anything"](https://github.com/msaelices/mojo-anything/blob/main/docs/lessons-from-rust-anything.md), which went through rust-anything's 967 commits. Its summary: "The hard part is making the verifier impossible to fool."

[^selftest]: The full list, with the check that refuses each wrong port, is in [docs/gate.md](https://github.com/saviorand/lean-anything/blob/main/docs/gate.md). The selftest takes about two minutes and runs in CI on Linux and macOS.

[^langs]: `escapeStringRegexp` from the JavaScript package escape-string-regexp, `Shellwords.shellescape` from Ruby's standard library and `Checksum` from Go's Adler-32 package. The recordings have 277 calls for JavaScript and Ruby and 104 for Go, made on Node 26.13.1, Ruby 4.0.10 and Go 1.27.5. The code is in [examples](https://github.com/saviorand/lean-anything/tree/main/examples), with each original's license at the top of its file.

[^adler]: Each time is for the same 1 MB on the same machine. A first array version took 1.6 nanoseconds a byte, because its `Nat` index checked on every step whether the number still fit in a machine word.
