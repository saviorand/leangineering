---
title: Porting code to Lean with lean-anything
excerpt: "I built lean-anything, a tool that ports functions from Python, JavaScript, TypeScript, Ruby and Go to Lean one at a time. It checks each port against the original, including on inputs the agent never saw, and then you prove properties about the port itself."
date: 2026-12-13
draft: false
image: lean-anything-og.png
---

![The loop this post describes. The original's answers check your properties before they are frozen, and the gate checks every port against the original. A refused port goes back to the agent. The dashed lines mark where a port that passes can still miss. Only Python has step 5 so far.](static/blog/lean-anything-loop.png)

## Introduction

I built [lean-anything](https://github.com/saviorand/lean-anything), a tool that ports functions to Lean one at a time and checks the port against the original at every step. It works on Python, JavaScript, TypeScript, Ruby and Go. Once the port matches, you can prove things about it. The proofs are about the same Lean code the checks ran, not about a separate model. Python programs can also switch to calling it in place of the original.

In my [last post](/blog/checking-agent-code/) I argued that rewrites are the easiest code to check, because the old code says what the new code has to do. lean-anything is built for that case. The idea and the name come from [rust-anything](https://github.com/erkamyaman/rust-anything), which ports whole apps to Rust the same way. Its README names the limit: "Not a proof. Rust Anything checks that a port matches the original program on the cases it ran." lean-anything runs the same kind of check and then adds the proofs.

Below I port CPython's `html.escape` with it, then show what the tool refuses, how the other languages work and what the proofs leave out. Figure 1 shows the loop. Like my other posts, this one borrows the layout of a math paper.

## Porting

lean-anything works on a unit at a time, which is a few related functions from one source file. There are four steps from the original to a Lean port you can trust.

**Construction 1 (The recording).** lean-anything runs the original on generated inputs, and in Python also on the calls your tests make if you ask it to. It saves what each call returned or which exception it raised. Edge cases such as empty strings and NaN are always included.

**Construction 2 (The port).** An agent writes the Lean version. The `diff` command replays every recorded call on it and shows where the two disagree.

**Definition 1.** A port *matches* the original if it gives the same result or raises the same type of exception on every recorded call and on two sets of held-out inputs. One set is fresh inputs, and the other is recorded inputs with one argument changed. Both are generated from a new seed each time the check runs, so the agent never sees them.

Here's an example. CPython's `html.escape` replaces five characters with HTML entities, one after the other:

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

The Lean port follows it line for line. Its `replaceChar` does what Python's `str.replace` does with a one-character pattern, working on the string's list of characters:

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

It matches the original on 472 recorded calls and 400 held-out ones[^escape]. That part is tested, not proved.

**Construction 3 (The properties).** You write down what each function must do as a Lean property. lean-anything checks the properties against the original's answers first, so a property the original breaks is refused before anyone tries to prove it. Then it freezes them, and the agent proves them about the port.

**Proposition 1.** For every string `s`, the output of `escape s quote` contains no `<` or `>`. If `quote` is true, it contains no `"` or `'` either.

*Proof.* Here is the first half as a property and a theorem about the port:

```lean
def noAngleBrackets (s : String) (quote : Bool) (out : String) : Prop :=
  '<' ∉ out.toList ∧ '>' ∉ out.toList

theorem escape_noAngleBrackets (s : String) (quote : Bool) :
    Props.noAngleBrackets s quote (Port.escape s quote) := by
  ...
```

The proof follows the five replacements. The second removes every `<` and the third every `>`. None of the entities that the five add contains an angle bracket. A second theorem does the same for quotation marks, and Lean checks both every time the port builds. ∎

**Construction 4 (The reference).** Once a port matches, `freeze` saves it as the reference. From then on, a new version of the port passes only with a theorem that it equals the reference on every input. That lets you rewrite a port to make it faster or clearer, and the properties carry over through the equality. The repository's Fibonacci example uses it to replace an exponential recursion with a linear-time one[^fib], and the Go example below to make a checksum as fast as Go's.

## The gate

The `gate` command decides when a port is done. It runs up to 19 checks and passes only if all of them pass. A check that can't run counts as failed.

Most of the checks are there because an agent rewarded for passing can make the problem easier instead of solving it. The authors of mojo-anything, which ports Python to Mojo, studied rust-anything's history and put it this way: "The hard part is making the verifier impossible to fool"[^lessons]. The `selftest` command tests that. It plants 15 wrong ports in a scratch project and checks that each one is refused by the check meant to refuse it (Figure 2)[^selftest]. They range from a port that memorized the recorded answers to a theorem added with Lean's kernel check turned off.

![The wrong ports that selftest plants, and the check that refuses each. A sorry is Lean's placeholder for a missing proof. The native_decide tactic trusts the compiler instead of Lean's kernel, and implemented_by tells Lean to run other code in place of the code that was proved.](static/blog/lean-anything-selftest.png)

The recording, the frozen properties and the reference can't change unless you pass a flag, and the gate prints each such flag on its first line. In Python, `enable` then switches your callers over to the Lean port with the original's signature, and `disable` switches them back.

## Other languages

The same loop works on JavaScript, TypeScript, Ruby and Go. Each language has a small driver, a program in that language that runs the original and sends lean-anything its answers. Everything after that is the same for every language, from the recording to the gate. The repository has one example for each language, all copied from code someone else wrote. Lean proves two properties of each port[^langs].

- `escapeStringRegexp`, from the JavaScript package escape-string-regexp, leaves no `-` in its output and returns text without special characters unchanged.
- `Shellwords.shellescape`, from Ruby's standard library, raises `ArgumentError` exactly when the text has a NUL character, and never returns an empty string.
- `Checksum`, from Go's Adler-32 package, keeps both 16-bit halves of the checksum below 65521, and returns 1 for no data.

Go needed one addition to the core, because its integers have fixed sizes. lean-anything reads the types from the Go function and gives each the Lean type of the same size. For example, `[]byte` becomes `ByteArray` and `uint32` becomes `UInt32`. Lean's `UInt32` wraps around on overflow as Go's does, so the port keeps Go's arithmetic as it is.

Here is the core of Go's Adler-32, the function that adds up the bytes, shortened by three repeated pairs of lines. It works through the input in pieces of at most `nmax` (5552) bytes, so the sums can't overflow before they're reduced modulo 65521:

```go
func update(d digest, p []byte) digest {
	s1, s2 := uint32(d&0xffff), uint32(d>>16)
	for len(p) > 0 {
		var q []byte
		if len(p) > nmax {
			p, q = p[:nmax], p[nmax:]
		}
		for len(p) >= 4 {
			s1 += uint32(p[0])
			s2 += s1
			// the same two lines for p[1], p[2] and p[3]
			p = p[4:]
		}
		for _, x := range p {
			s1 += uint32(x)
			s2 += s1
		}
		s1 %= mod
		s2 %= mod
		p = q
	}
	return digest(s2<<16 | s1)
}
```

And here is the port. Each of Go's loops becomes a recursive function. `sums` adds up the bytes of one piece, and `go` takes the pieces one after another:

```lean
def sums (q : ByteArray) (h : q.size < USize.size) (i : USize) (s1 s2 : UInt32) : UInt32 × UInt32 :=
  if hi : i < q.usize then
    let s1 := s1 + (q.uget i (by ...)).toUInt32
    sums q h (i + 1) s1 (s2 + s1)
  else (s1, s2)

def update (d : UInt32) (p : ByteArray) : UInt32 :=
  go p 0 (d &&& 0xffff) (d >>> 16)
where
  go (p : ByteArray) (k : Nat) (s1 s2 : UInt32) : UInt32 :=
    if k < p.size then
      let r := sums (p.extract k (k + nmax)) (size_extract_lt p k) 0 s1 s2
      go p (k + nmax) (r.1 % mod) (r.2 % mod)
    else (s2 <<< 16) ||| s1
```

Lean wants proofs where Go checks while the program runs. `uget` reads a byte only with a proof that the index is inside the piece. `sums` takes a proof `h` that the piece is small enough for a machine-size index, which `size_extract_lt` gives for every piece. Each recursive function also needs a proof that it stops, which I've left out here.

The first Go port read the bytes as a list, with `take` and `drop` for the pieces. It's frozen as the reference.

**Proposition 2.** For every byte array, the port above gives the same checksum as the first port.

*Proof.* The proof follows the pieces one at a time. For each piece, `sums` adds the same bytes in the same order as the list version does with `take` and `drop`. So the two leave the same sums. ∎

The rewrite was for speed. On 1 MB, the list version takes about 26 nanoseconds a byte. A first array version took 1.6. It indexed the array with `Nat`, Lean's integer of any size, which checks on every step whether the number still fits in a machine word. With a machine-size `USize` index, the port takes 0.35 nanoseconds a byte, and Go's own `hash/adler32` takes 0.34[^adler-speed].

Only Python has `enable` so far. In the other languages the port stays beside the original. The gate fails when the original's source changes, so running it in CI keeps the two in step.

To call the port itself from another language, there's [Lungo](https://machinefabric.com/lungo/). It turns a Lean project into packages for Go, TypeScript, Python, Swift, Rust and C. I tried it on the Adler-32 port. It generated this Go function:

```go
func Checksum(data []byte) (result uint32, err error)
```

It gave the same checksums as Go's own `hash/adler32` on 10,008 random inputs of up to 1 MB[^lungo]. It was 20 times slower than the same port compiled by Lean, at about 7 nanoseconds a byte.

## Limits

**Remark 1 (Outside the proof).** Matching the original is tested, not proved. The conversion of values between the original's language and Lean is trusted. So are the driver, the worker process the port runs in, the Lean compiler and the original's runtime, such as CPython or Node. Every gate run goes through all of them, so they're tested, but no theorem covers them. Each call from Python goes to the worker over a pipe and takes about 17 microseconds[^speed].

**Remark 2 (What it ports).** lean-anything ports functions that compute a result from their arguments, such as parsers and validators. Code that does I/O or uses classes stays in the original language for now, and so do Go's structs and methods. In Python, the `analyze` command tells you which functions those are before you start.

**Remark 3 (Who wrote it).** Claude Code wrote lean-anything and all five example ports and proofs at my direction. None of the ports found a bug, since the originals are small and well tested. It's version 0.1.0, and nobody else has used it yet.

**Question 1.** How well do agents port real code with lean-anything? In Dan Luu's evals, agents told to use Lean beside their Rust code did no better than agents given no instructions[^luu]. Here the agent writes the program itself in Lean, with a checker that points at every disagreement with the original. His evals didn't test that setup. I haven't measured it either, so this remains open.

## Getting started

You need Python 3.10 or later and [elan](https://github.com/leanprover/elan), Lean's installer. To port from another language, you also need Node, Ruby or Go:

```sh
uv tool install git+https://github.com/saviorand/lean-anything
lean-anything doctor     # checks Lean and each language's runtime
```

In Claude Code you can also install it as a plugin, which comes with a skill that teaches the agent the loop. The [README](https://github.com/saviorand/lean-anything) has the commands for both and walks through the rest. If you port something with it, I'd like to hear how it went, in the GitHub issues or on the [Leangineer Discord](https://discord.gg/ACKNs7ZJPj).

---

[^escape]: The recording has 9 edge cases and 463 generated calls. The held-out inputs are 200 fresh ones and 200 recorded ones with one change. The gate takes 3 to 7 seconds on my M1 MacBook Pro, depending on how much Lean has to rebuild. The code is in [examples/html_escape](https://github.com/saviorand/lean-anything/tree/main/examples/html_escape), with the original copied from CPython under the PSF License.

[^fib]: The unit limits `n` to the range -5 to 25 to keep the original's running time short, so the recording holds all 31 inputs. Two properties are proved about the literal translation and carried over to the linear version by the equality. One says the result has n + 1 numbers when n ≥ 0 and the function raises `ValueError` when n < 0. The other says no number in the result is negative. The code is in [examples/fibonacci](https://github.com/saviorand/lean-anything/tree/main/examples/fibonacci).

[^langs]: The recordings have 277 calls for JavaScript and Ruby and 104 for Go, made on Node 26.13.1, Ruby 4.0.10 and Go 1.27.5. Every port matches all of them, and 304 to 400 held-out calls. On the same machine, the gate takes 3 to 4 seconds for JavaScript, 3 to 5 for Ruby and 6 to 10 for Go. The code is in [examples](https://github.com/saviorand/lean-anything/tree/main/examples), with each original's license at the top of its file.

[^adler-speed]: Each time is for the same 1 MB on the same machine, from a Lean program that chains 20 to 100 checksums and from Go's benchmarks. The `USize` index is exact because a piece has at most 5552 bytes and a `USize` has at least 32 bits, which is what `size_extract_lt` proves.

[^lungo]: Lungo 1.132.0, with the port's Lean file copied unchanged except for one unused import of lean-anything's library. The inputs included runs of 0xff bytes and the lengths around 5552 bytes where the port starts a new piece. The time is from Go's benchmark on 1 MB on the same machine. A call through Lungo also costs about 0.2 microseconds on its own.

[^lessons]: mojo-anything, ["Lessons from rust-anything"](https://github.com/msaelices/mojo-anything/blob/main/docs/lessons-from-rust-anything.md). It covers rust-anything's 967 commits from 16 November to 2 December 2026. Its second lesson is to have a selftest from day one. When rust-anything added one, it found a port that called the original for every answer and still passed.

[^selftest]: The full list, with the check that refuses each wrong port, is in [docs/gate.md](https://github.com/saviorand/lean-anything/blob/main/docs/gate.md). The selftest takes about two minutes and runs in CI on Linux and macOS.

[^speed]: Measured with Python's `timeit` over 20,000 calls to the enabled `escape` port on the same machine. Calling the port in-process through [Nerodia](https://github.com/leanprover/nerodia), which builds Python modules in Lean, is planned.

[^luu]: See Remark 4 of my [last post](/blog/checking-agent-code/), which goes through Luu's [Astra evals](https://danluu.com/astra-testing/). The gaps there were within the noise, but neither task showed Lean helping.
