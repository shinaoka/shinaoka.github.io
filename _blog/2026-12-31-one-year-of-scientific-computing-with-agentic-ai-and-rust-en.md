---
layout: single
title: "What I Learned from a Year of Building a Scientific Computing Stack with Agentic AI and Rust"
date: 2026-12-31 12:30:00 +0900
lang: en
excerpt: "Working with AI coding agents in natural language has changed how researchers relate to programming languages. This year-end review covers why I unified everything from research prototyping to HPC foundations in Rust, how we designed a composable numerical stack, mechanical verification of AI code, a 5-layer Agent Swarm across dozens of repositories, and why an open developer community matters."
permalink: /blog/one-year-of-scientific-computing-with-agentic-ai-and-rust/
toc: true
toc_label: "Contents"
lang_switcher: "**Language:** [日本語](/blog/agentic-ai-to-rust-de-kagakugijutsukeisan-1nen-ja/) / English / [简体中文](/blog/agentic-ai-and-rust-scientific-computing-one-year-zh/)"
---

## Summary

Discussing algorithms with generative AI agents in natural language and running implementation, testing, and optimization in mechanical loops has become my daily research routine. That shift has changed the criteria for choosing a programming language. The old criteria assumed that humans typed code by hand and read every detail with their own eyes. Once that assumption disappears, there is little reason to split exploratory prototyping and production backends across two languages. Using a single compiled language from early trials down to HPC infrastructure is simpler and more rational. Furthermore, my goal is not a standalone monolithic application. I want a composable ecosystem in which multiple research groups publish, combine, and fork building blocks. Rust pairs Cargo's package management with GC-free multi-threaded CPU control, making it the strongest foundation available today.

Even when AI writes code quickly, generating an entire large codebase directly in raw machine code does not work. Generating code is easy, whereas verifying its correctness is hard. Strong type systems, mechanical tests, numerical oracles, and eventually formal verification only become more important. Meanwhile, the human researcher's job has moved away from reading every line of implementation. Our role now is designing shared abstractions on which an ecosystem can stand, such as the thread-team substrate [`threadteam`](https://github.com/tensor4all/threadteam-rs) and a loosely coupled numerical stack, while owning problem formulation and verification criteria.

To keep dozens of interdependent repositories moving, we operate a 5-layer [`agent-swarm`](https://github.com/shinaoka/agent-swarm) over a self-hosted Matrix server. It splits context and responsibility by layer and pairs cross-provider model reviews with automated checks. Now that coding speed has scaled, the next bottleneck is diverse physical hardware for reproducible benchmarks. Above all, we need an open developer community that grows both the core stack and real applications such as first-principles codes. Rust itself is not the final endpoint either. By accumulating algorithms, clear specifications, test suites, and partial formal proofs as portable assets, we can stay ready to migrate alongside AI when next-generation languages mature five or ten years from now.

---

## Foreword: Where We Stood a Year Ago and Where We Are Today

About a year ago, between December 2025 and January 2026, I published the following articles and notes on language choice in scientific computing:

- [Why I Migrated from C++ to Rust (Development Experience in the Age of Generative AI)](https://shinaoka.github.io/blog/why-i-migrated-from-cpp-to-rust-development-experience-in-the-age-of-generative-ai/) (December 2025; [Japanese original](https://shinaoka.github.io/blog/naze-cpp-kara-rust-he-ikoushitaka/))
- [On Julia's future (Developer Experience in the Era of Generative AI)](https://shinaoka.github.io/blog/on-julias-future-developer-experience-in-the-era-of-generative-ai/) (January 2026, co-authored with Satoshi Terasaki; [Japanese original](https://shinaoka.github.io/blog/julia-no-ikirumichi/))
- [Agentic AI Coding × Rust](https://shinaoka.github.io/docs/agentic-ai-coding-rust)

In my computational physics research, I have worked with Fortran, C++, Python, Julia, and Rust. A year ago, I envisioned a two-tier split: write solid backend libraries in Rust, and run day-to-day research trials in Julia. At the end of *On Julia's future*, however, we also made this prediction:

> Once an era arrives where natural language can handle everything end-to-end, from data analysis to visualization (it is near), humans do not care what tools the AI uses behind the scenes. At that point, the role of dynamic programming languages as a bridge between humans and machines will be replaced by natural language.

After spending 2026 building and operating a numerical stack with autonomous coding agents (Agentic AI) and Rust, that prediction has become my everyday workflow. This post is not an argument that "I like Rust, so I use Rust." It is a one-year record of **how generative AI changed the relationship between researchers and programming languages, and how our software architecture and development organization changed as a result**.

---

## 1. Why I Unified Even Day-to-Day Research Prototyping into Rust

### What Changes When Humans Stop Reading Code Line by Line

Looking back, I have not opened a Jupyter Notebook once in over a year.

My research workflow today is straightforward. I discuss physics and algorithms in chat with models such as ChatGPT or Claude, have AI agents write the code and tests, and read the execution and verification reports they return. I rarely write implementation code by hand anymore, nor do I read every detail of generated source code line by line. That shift changed how I choose languages.

When humans wrote and read every line themselves, short code in Python or Julia and interactive REPLs or Notebooks mattered a great deal. Once a researcher works in natural language and no longer inspects low-level lines directly, code brevity stops being essential. Modern AI models also generate tokens fast. What a researcher needs is **for AI to write robust code and for the results to be mechanically verifiable**.

At that point, even exploratory trials can start directly in Rust. Scientific computing has long wrestled with the "two-language problem," where dynamic prototyping and static production code live in separate worlds. Julia tried to solve it by making a dynamic language fast. In AI-assisted research, a simpler solution works: **use a compiled language, Rust, across every layer from HPC foundations to daily research prototyping**.

### My Current View on Julia, After Years of Advocating It

Because I spent several years advocating Julia, I want to explain clearly why I changed direction. This conclusion comes from my own workflow and experience in large-scale numerical computing. It is not meant as a universal verdict for every Julia user or every computational field.

In the circles I follow, I see several projects rewriting large numerical codes in Rust. By contrast, I see less momentum behind starting new large-scale numerical codes in Julia. Julia still has clear value in education, such as helping high-school or undergraduate students explore numerical concepts for the first time. Even there, it is one option alongside Python, C, and Rust rather than the only choice. For students starting practical thesis research at the bachelor's, master's, or doctoral level, I would start directly with Rust today.

Personally, I suspect Julia may find a clearer role by focusing on education rather than chasing peak performance further. At least for myself, I am no longer someone who promotes Julia for HPC.

---

## 2. Why a Package System Still Matters in the AI Era: Monolithic App vs. Ecosystem

### Language Requirements Depend on What You Are Building

If AI generates code fast, do we still need package managers or external libraries? The answer depends on what you want to build. **Are you building a standalone monolithic application, or an ecosystem of composable libraries shared across a research community?**

If you only want a self-contained application, you can ask AI to write custom routines as needed or copy code directly into your repository. That is not my goal. I want a **composable ecosystem**. Small research groups publish focused libraries built on their expertise. Other groups pull in those pieces, combine them, fork and adapt them when specifications differ, and publish new libraries on top.

Why does that still matter with AI? Take dense linear algebra. Low-level tuning for specific hardware remains hard. An ordinary physicist starting a new project does not want to re-tune kernels from scratch for a CPU's cache hierarchy every single time. Sharing tested, optimized packages that others can depend on or fork remains essential even in the AI era.

### Putting Automatic Differentiation in Perspective and Keeping `tenferro` Non-Monolithic

From the same perspective, the role of **automatic differentiation (AD)**, popularized in scientific computing by PyTorch and JAX, is also likely to shift somewhat.

AD is convenient when composing complex models from many operations and experimenting with gradients. If you only need fast derivatives of a specific physical quantity or function, however, the picture changes. Today AI can derive analytic derivatives symbolically and implement them as specialized, optimized kernels. In both speed and memory use, specialized derivative routines often beat general-purpose AD. For instance, [`llmlip.rs`](https://github.com/mizukami-group/llmlip.rs), a fast inference engine for machine-learning interatomic potentials (MLIPs) from Wataru Mizukami's group at Osaka University, runs without PyTorch's autograd by using hand-written VJP and JVP kernels.

With that in mind, our tensor runtime **[`tenferro`](https://github.com/tensor4all/tenferro-rs)** treats **AD strictly as opt-in**. It supports both eager mode and JAX-style traced AD (VJP, JVP, HVP, including complex SVD and QR) so researchers coming from Python have a smooth path. At the same time, users who prefer analytic derivatives or direct kernel calls pay no AD overhead.

We also avoided making `tenferro` a monolithic framework. Underneath `tenferro` sit small, standalone crates that do not depend on `tenferro` at all:

- **[`colmat-rs`](https://github.com/tensor4all/colmat-rs)**: pure-Rust dense and sparse linear algebra (derived from [`faer`](https://codeberg.org/sarah-quinones/faer))
- **[`strided-rs`](https://github.com/tensor4all/strided-rs)**: shared strided multidimensional array views and permutations
- **[`tcontract-rs`](https://github.com/tensor4all/tcontract-rs) / [`cpueinsum-rs`](https://github.com/tensor4all/cpueinsum-rs)**: transpose-free tensor contraction and N-ary einsum kernels
- **[`tlinalg-rs`](https://github.com/tensor4all/tlinalg-rs)**: batched SVD, QR, and Hermitian eigendecomposition

Users can skip `tenferro` altogether and combine or fork these lower-level crates directly. A loosely coupled stack of small crates fits AI-era scientific computing well.

### Three Requirements for a Scientific Computing Foundation

Based on this experience, my requirements for a foundational scientific computing language come down to three points:

1. **A package system that supports a composable ecosystem.**
   Small groups must be able to publish independent pieces that others recombine. Spreading this workflow in scientific computing was a major contribution of Julia. Rust carries that advantage forward with Cargo and [crates.io](https://crates.io/), while adding multi-crate workspaces and one-command `cargo publish` from the terminal.
2. **Scalability for large codebases through a strong type system and ownership.**
   When multiple AI agents edit dozens of crates in parallel, trait bounds, algebraic data types, ownership and borrowing rules, and `Send` / `Sync` checks act as contracts between components. Catching mismatches and data races at compile time rather than waiting for a runtime path to trigger is key to scaling AI-driven development.
3. **Full control over multi-threaded CPU performance.**
   GPUs matter, yet CPU performance remains central in scientific computing. GPU code mostly calls lower-level runtimes like CUDA or ROCm, so it is relatively independent of the host language. Multi-threaded CPU code, by contrast, needs zero garbage-collection (GC) pauses and fine control over thread placement and scheduling.

Today, Rust is the only language I see that satisfies all three at once.

### Addressing the Question: "Isn't C++ the Standard for HPC?"

Many HPC practitioners will reasonably ask: "Isn't C++ the standard choice for HPC, especially when GPU ecosystems like CUDA are built around C++?"

I know C++ dominates HPC today, and I have no intention of rejecting C++ libraries or low-level GPU stacks like CUDA. Our own stack loads runtimes such as CUDA and MPI dynamically at execution time, and exposes C ABIs callable from C, C++, and Fortran.

The main reason I do not choose C++ as our base language is the lack of a single standard package system. C++ has several competing build tools and package managers. Whenever a group publishes a library with dependencies for other groups to use, building a setup that works reliably across machines is hard, and downstream users often struggle to compile it. I experienced that friction repeatedly when maintaining C++ libraries.

Some argue that because AI agents can now resolve dependencies and compile GitHub repositories for you, lacking a package manager no longer matters. If you only want to build a standalone application once on your own machine, that often works now. A living ecosystem is different. When multiple groups continuously update and combine dozens of libraries, and AI agents run hundreds of cross-repository builds and tests every day, ad-hoc AI build fixes per machine do not scale in reproducibility or cost. Deterministic dependency resolution frees AI from fixing build scripts so it can focus on algorithms and verification.

Knowing that C++ currently leads in HPC, if we are building a new composable ecosystem with AI agents, I want to help pioneer Rust in HPC.

---

## 3. The Most Important Design Decision in `tensor4all`: `threadteam`

Writing in Rust does not make numerical code fast by magic. Rust lacked an HPC parallel execution layer, so we had to build one ourselves.

Parallelism is not part of the Rust language standard. [Rayon](https://github.com/rayon-rs/rayon) is convenient for work-stealing parallelism, but it lacks the fine controls HPC requires. Those include pinning threads to specific cores, splitting threads into sub-teams held across calls, and controlling how idle threads wait on shared nodes.

Our **[`tensor4all`](https://tensor4all.org/)** project started full-scale Rust development in January 2026. It now forms a [pure-Rust numerical stack](https://tensor4all.org/tensor4all-meta/stack/) across 56 repositories and more than 150 crates. Our most important design decision was extracting thread management into a standalone shared crate, **[`threadteam`](https://github.com/tensor4all/threadteam-rs)**. Over time, we want `threadteam` to serve a role in Rust similar to OpenMP. Any external numerical library can use it on its own, outside our stack. Because it has no global thread pool, it runs safely inside MPI jobs or other language runtimes.

### Why Existing Vendor Libraries Such as MKL Are Not Enough

On top of `threadteam`, we built **[`colmat`](https://github.com/tensor4all/colmat-rs)**, a pure-Rust dense and sparse linear algebra library forked and reworked from `faer`. A natural question is why we did not just call vendor BLAS and LAPACK libraries like Intel MKL, AMD AOCL, or OpenBLAS.

First, consider single-library speed. Our [public `colmat` benchmarks](https://tensor4all.org/colmat-benchmark/) test `colmat` 0.34.0 across 720 cells per vendor (`f64` and `c64`, sizes `n = 32` to `768`, 1 to 8 threads). In provisional runs on an AMD Zen 5 host (Ryzen AI 9 HX 470), `colmat` beats Intel MKL 2026.2 in 615 of 720 cells (85%, median ratio 1.32x). It beats OpenBLAS 0.3.32 in 620 cells (86%, median 1.23x) and AMD AOCL 6.0.0 in 392 cells (54%, median 1.01x). On a 64-core AMD EPYC 7702P (Zen 2, 16 to 60 threads against MKL), it wins 141 of 180 cells. We also publish every case where vendor libraries win, including small `eigh` and `qr` calls, certain GEMM shapes, and MKL runs on Intel Xeon (Cascade Lake). Beating vendor code everywhere is not the goal; what matters is confirming that pure Rust can reach competitive performance.

The **deeper reason to keep linear algebra in pure Rust, however, is the programming model**.

Suppose a 128-thread CPU node is split into 8 teams of 16 threads, and each team runs medium or small matrix multiplications and factorizations in parallel. Tensor network codes and multi-level numerical algorithms need this kind of nested parallelism routinely.

Vendor thread-count setters and OpenMP nesting exist, of course. Yet standard BLAS and LAPACK interfaces date back to Fortran before threads. They **offer no way for a caller to pass an explicit thread team (which pinned threads on which cores to use) as an argument**. When an outer parallel loop calls an inner parallel linear algebra library, pools often spin against each other, oversubscribe cores, or drop back to one thread.

While tuning `colmat` and `threadteam`, we saw thread control affect runtime as much as flop count. On a 64-core EPYC running 16-thread QR (`n = 512`), unpinned runs hit slow outliers in 11 of 20 trials, whereas pinning reduced outliers to 0 of 20. On a Ryzen host running LU (`n = 512`), placing the leader thread together with the workers cut runtime from 231 ms to 0.9 ms. Holding a team across calls cut `n = 128` GEMM dispatch on a 64-core machine from 16 ms to 0.02 ms. You cannot tune any of this from outside a library that hides its own threads.

If you optimize bottleneck kernels with SIMD or inline assembly, C, C++, and Fortran can reach the same single-kernel speed. That does not hold for languages with a garbage collector or limited thread control. In multi-threaded workloads, code tweaks alone cannot bypass runtime limits. And when comparing Rust with C, C++, or Fortran, Cargo makes it far easier to combine a thread layer like `threadteam` with kernel crates like `colmat`, `tcontract`, and `tlinalg` across systems. More than tuning a single library, **choosing shared abstractions that a whole ecosystem can build upon** is a key job left to researchers.

---

## 4. Optimization, Trust, and Formal Verification When AI Writes Numerical Code

### From Visual Inspection to Benchmark-Driven Mechanical Optimization

Some collaborators feel humans must inspect source code directly, arguing that reading code reveals optimization ideas. In my experience with `tensor4all`, AI agents already perform the optimization work. We build benchmark suites and profiling setups, and agents run them mechanically to find and remove bottlenecks.

Having humans read inner loops line by line to hunt for micro-optimizations matters much less now. Even if tuned code is harder to scan casually, that is less of an issue when humans do not hand-edit those lines daily. This does not mean ignoring design or maintainability. Humans still own the overall layering, crate boundaries, public APIs, and numerical algorithms. AI and mechanical checks handle low-level coding and iterative tuning.

### Why I Disagree with "Human Code Is Trustworthy, AI Code Is Not"

In scientific computing, many still feel human code is trustworthy while AI code is unsafe. That split does not ring true to me. No human visually checks every path and edge case of a large numerical code either, and many human-written research codes run with thin tests. Human authorship alone guarantees nothing.

Our work on [`tenferro-sci-rs`](https://github.com/tensor4all/tenferro-sci-rs), a pure-Rust collection of SciPy-equivalent routines, illustrates this clearly. We test implementations mechanically against reference values from SciPy ([`xsf`](https://github.com/scipy/xsf) and `scipy.optimize`), arbitrary-precision [`mpmath`](https://github.com/mpmath/mpmath), and [`scipy/xsref`](https://github.com/scipy/xsref). Alongside bugs in our own Rust code, **these checks uncover bugs in the upstream libraries and reference tables themselves**. We log these findings in [`docs/upstream-issues.md`](https://github.com/tensor4all/tenferro-sci-rs/blob/main/docs/upstream-issues.md).

- **Accuracy loss in reference tools and tables**: `mpmath`'s Hurwitz zeta `mp.zeta(s, a)` lost relative accuracy for tiny values; we reported this and it was fixed upstream ([mpmath/mpmath#1198](https://github.com/mpmath/mpmath/issues/1198), [PR #1199](https://github.com/mpmath/mpmath/pull/1199)). In `scipy/xsref`, 54 rows of the `beta` and `betaln` tables were computed at fixed precision (`dps=100`). When arguments differed widely in magnitude, the reference values themselves were wrong, leaving tolerances set to `1.0` or `inf` where regressions would pass silently.
- **Cancellation and overflow in SciPy**: In complex hypergeometric `2F1` and Kummer `1F1`, mechanical tests caught severe cancellation. For one input with true value `-5.698 + 5.244i`, SciPy 1.16.3 returns `1.23e26 + 2.03e26i` (see [scipy/xsf#463](https://github.com/scipy/xsf/issues/463) and [tenferro-sci-rs#353](https://github.com/tensor4all/tenferro-sci-rs/issues/353)). At `|Re z| >= 710`, multiplying `exp(z)` and `exp(-z)` separately produced `NaN` (`inf * 0`) for finite results ([tenferro-sci-rs#175](https://github.com/tensor4all/tenferro-sci-rs/issues/175)). Tests also caught overflow and sign flips near float limits in `scipy.optimize` differentiation and 1D minimization.

Matching an older library is not enough by itself. Applying code to frontier physics problems with unknown answers, such as a new perturbation theory, is naturally daunting. Yet human visual review never guaranteed complex code was bug-free either. What counts is not who typed the code. What counts is running systematic, continuous checks covering edge cases, precision, overflow, zero steady-state allocations, and nightly suites such as `colmat`'s [16 official LAPACK 3.12 test suites](https://github.com/tensor4all/colmat-rs/blob/main/docs/lapack-validation.md).

Finding upstream bugs during this work also highlighted another shift. When an upstream project rejects or restricts AI-assisted Issues, reporting bugs back becomes hard. In our workflow, Issues and Pull Requests are no longer written by hand only for human readers; they carry reproducers and verification data as interfaces for AI agents. Different maintainers have different constraints, so nobody can force this workflow on everyone. Still, my honest feeling today is that software continuously tested and run with AI is more reliable, and working with developers who share that workflow through AI is much more efficient.

### "Why Not Have AI Emit Raw Machine Code?" Generation Is Easy, Verification Is Hard

At workshops, people sometimes ask: "If humans no longer read source code, why use Rust at all? Why not have AI output raw machine code or assembly?" I do not think that works.

For isolated hotspot kernels, such as GEMM microkernels or Osaka University's MLIP inference engine [`llmlip.rs`](https://github.com/mizukami-group/llmlip.rs), letting AI optimize down to low-level intrinsics or machine code is effective and will grow more common.

Emitting a library or application of hundreds of thousands or a million lines directly in machine code, however, is pointless. **For AI, generating code is easy, while verifying code is hard.** The reason we can run many AI agents across dozens of repositories today is that Rust's type system and ownership check contracts across module boundaries at compile time, giving large-scale development its scalability. Of course, in numerical computing type checking is still only a necessary condition alongside the numerical checks described above. Without structure and type safety, errors in large machine-code programs multiply until verification becomes impossible.

Consider **[Rattle](https://github.com/anthropics/rattle)**, an experimental systems language released as a research preview by Anthropic. Instead of dropping down to raw machine code, Rattle combines **Rust-like syntax and types with dependent types and mechanized precondition/postcondition proofs**. Because AI writes large volumes of code and line-by-line human review becomes the bottleneck, languages with strong types and machine-checkable specifications gain value.

### Moving Toward Formal Verification

No test suite can prove a program right for every possible input. Long term, bringing **formal verification** into scientific libraries is the right direction.

As the overhead of having AI write formal proofs drops, we can state mathematical and structural properties formally and check mechanically that code obeys them. Humans still have to verify that the formal specification matches the intended physics. Together, that gives a double check between human intent and machine proof. In `tensor4all`, we have started small trials, including [Kani](https://github.com/model-checking/kani) model checking in [`colmat-next`](https://github.com/tensor4all/colmat-next-rs) and [Creusot](https://github.com/creusot-rs/creusot) proofs for contiguous buffer splits in `tenferro`.

---

## 5. Agent Swarm: Operating Dozens of Repositories and 10 to 20 Concurrent Workers

### Why Hierarchical Multi-Agent Management Became Necessary

Once `tensor4all` grew to 56 repositories and over 150 crates, single-repository workflows stopped scaling. Cross-ecosystem features regularly require multi-repository chains: updating an upstream base crate, propagating it through mid-level libraries, and updating downstream applications.

Tracking those chains by hand is hard, and one person directly steering 10 to 20 AI workers hits cognitive limits. We needed more than parallel models; we needed a system that **splits context windows, scopes responsibilities, and coordinates dependencies**. That is why we built **[`agent-swarm`](https://github.com/shinaoka/agent-swarm)**. After we adopted it in October 2026, monthly merged PRs across our organization rose from roughly 200 to 300 to over 1,200 to 1,400.

### A 5-Layer Architecture on a Self-Hosted Matrix Server

![5-layer Agent Swarm architecture over a self-hosted Matrix server](/assets/images/agent-swarm/agent-swarm-hierarchy-en.svg)

Our current system has five layers. Humans and agents communicate on a self-hosted **[Matrix](https://matrix.org/)** server:

1. **Human Researcher (Shinaoka)**: sets scientific problems and makes final architectural calls.
2. **Human-Facing Session (capable models such as ChatGPT/GPT or Claude)**: sits between the human and the Superagent, keeping past context to catch mismatches or oversights between instructions and reports.
3. **Superagent**: watches the whole ecosystem, manages Leads, and coordinates cross-repository tasks.
4. **Lead Agents**: own specific projects or repository groups, coordinate upstream and downstream changes, and assign design, coding, and review tasks to workers.
5. **Workers (10 to 20 concurrent)**: handle concrete tasks such as design drafts, coding, testing, debugging, and PR reviews. Leads and the Superagent focus on light coordination and spawn dedicated workers when deep design or heavy PR review is needed.

This hierarchy is less a ranking of model intelligence than **a split of context windows and responsibilities**.

Our first version in October 2026 had no Lead layer; the Superagent managed all workers directly. As projects grew, the Superagent's context filled up and errors increased. Adding Leads and placing a human-facing session above the Superagent brought clear gains:

- Multi-repo task chains (A → B → C) rarely drop or stall mid-way.
- Simple state mistakes, like thinking an already-published crate still needs a release, get caught by the upper session.
- Upper agents see overall progress clearly without loading every repository's details into one context.

### Shared Decision Criteria and Cross-Provider Mutual Review

To keep decisions consistent, we maintain shared rules ([`tensor4all-agent-rules`](https://github.com/tensor4all/tensor4all-agent-rules)) referenced by all repositories alongside local READMEs. The Superagent and Leads also read records of past design decisions. For hard new designs, I open a separate Claude or GPT session outside the Swarm to work through the design first. Once settled, we file a GitHub Issue and hand execution, review, and verification to Agent Swarm.

For cost efficiency, we mix subscriptions and APIs and use **DeepSeek V4.1 Flash** heavily among our workers. It is inexpensive and capable enough to run 10 to 20 agents continuously. When a worker slips, the upper session, automated gates, and **cross-provider mutual review** catch it.

Specifically, our worker pool mixes DeepSeek, Gemini, Claude, and GPT. **Before merging any PR, a model from a different provider family must review the full diff.** If DeepSeek wrote the PR, GPT, Gemini, or Claude reviews it; if GPT wrote it, Claude or Gemini reviews it. Mixing model families catches blind spots better than single-model loops. Cross-review is not a guarantee on its own, so it always runs alongside automated tests, benchmarks, and design rules.

### Rust's Main Pain Point at Multi-Agent Scale: Build Times and Intermediate Artifacts

Running this setup has highlighted my main frustration with Rust: compile weight and, above all, **the disk size of intermediate build directories (`target/`)**.

Compile times alone are slower than Go, of course. Compared with C++ or Julia (including initial JIT and precompilation) in scientific computing, though, single-workspace compile times do not bother me much. Lower optimization levels in dev builds and well-split crates keep routine builds reasonable.

The problem shows up when eight agents run in separate Git worktrees on one mini-PC. Cargo duplicates compiled dependency artifacts inside each worktree's `target/` directory. Redundant builds pile up, and a 1 TB SSD fills up. Because DWARF debug info accounts for most of that bloat, our rules set `debug = 0` across all default profiles.

Unlike runtime GC pauses or thread-control limits, build times and disk space **can be overcome with hardware** by adding CPU cores and larger SSDs. It is not a showstopper. Still, AI agents repeat `implement → compile → test → fix` loops constantly, so faster builds and smaller caches directly speed up research.

Tools addressing this exact issue are arriving quickly:

- **[Kache](https://github.com/kunobi-ninja/kache)**: a compiler cache that shares Rust artifacts across worktrees and repositories, which we already use in production.
- **[Forge](https://forge.prismsdk.dev/languages)**: a new drop-in Rust compiler effort advancing quickly with AI. On my development machine, Forge already compiles and passes tests for most of `tensor4all`. Full compatibility across platforms and LLVM-grade runtime optimization are not guaranteed yet, and runtime optimization still has room to improve. Even so, features like cross-worktree sharing, function-level incremental reuse, and easier shared-library dev builds look promising.

Fast tooling progress like this reflects **Rust's broad community spanning industry as well as academia**. Build speed and storage under parallel agent workloads affect companies and systems engineers everywhere, so the wider ecosystem invests heavily in fixing them, and our research benefits directly.

---

## 6. What Comes Next: Benchmark Hardware, Developer Community, and Mainstream HPC Applications

### Hardware, Not Coding Speed, Is Becoming the Bottleneck

With software output scaled by Agent Swarm, the bottleneck is shifting to **benchmark hardware**.

Tuning numerical code requires reproducible measurements on quiet machines. Studying multi-threaded CPU scaling and NUMA placement requires dedicated dual-socket and multi-socket servers that we do not have in our lab. Today we combine temporary AWS instances with supercomputers at ISSP. Counting high-end GPUs too, one university lab cannot buy every relevant platform on its own.

Reaching a point where vendors like AMD or Intel provide access to test hardware would help greatly, so we plan to engage actively with the HPC industry. At the same time, both overcoming hardware limits and advancing the science depend on **the human developer community**.

### Building an Open Developer Community, Not Just Publishing Code

When Agent Swarm lets one lab generate so much code and tests, it is easy to imagine doing everything alone. Uploading crates to crates.io, however, does not make an ecosystem. **An ecosystem is the community of researchers and developers who use, discuss, and grow those tools together.**

Regardless of coding speed, one researcher or one lab cannot cover every physical problem, invent every algorithm, or test across every supercomputer. Collaboration can take many forms: co-maintaining core crates, running applications and reporting bottlenecks, building new domain libraries on top, or forking crates to test ideas.

That is why `tensor4all` focuses on growing an [open international developer community](https://tensor4all.org/community.html) rather than just pushing code. Five research groups in Europe and Asia serve as long-term core groups, and maintainership is spread across institutions. Through our [open Matrix space](https://tensor4all.org/matrix.html), monthly online meetings, and in-person workshops, we also share rules for human-AI collaboration and scientific credit (citations and provenance). Beyond `tensor4all`, I hope to help grow the wider **Rust scientific computing and HPC community** in Japan and abroad.

In an era when AI can write individual programs, I hope building shared foundations and open developer communities will be recognized and valued more fairly as an important scholarly contribution by researchers.

### Beyond Generic Backends: Moving into First-Principles Codes and Mainstream HPC

Julia adoption stayed mostly within parts of academia like physics and math rather than spreading across production HPC, and I view that as an important lesson. To keep scientific Rust from staying in a small niche, generic numerical backends are not enough.

We need to **build and migrate large-scale scientific applications used heavily on supercomputers, such as first-principles electronic-structure codes, in Rust**. I have started an experimental plane-wave first-principles code in Rust called **[`tenro`](https://github.com/shinaoka/tenro-rs)**. Growing such applications across multiple groups rather than inside one lab can bring hardware vendors, supercomputing centers, and computational scientists together.

### Closing Thoughts: Rust Itself Is Not the Final Destination

Finally, **I am not tied to the Rust language for its own sake**.

Rust was designed for humans before generative AI arrived. It is an excellent language, yet it may not be the final answer for the AI era. Projects like Anthropic's [Rattle](https://github.com/anthropics/rattle) already explore building formal verification directly into the language and toolchain. Rattle itself is an unmaintained research preview today, not a practical migration target.

Ecosystems take years to mature, so new languages will not take over soon, and switching languages every year makes no sense. On a five- to ten-year timescale, though, a language combining strong packaging, multi-threaded CPU performance, and native formal verification may mature. When it does, we can migrate again.

For that reason, while using Rust today, we avoid tying our designs too tightly to Rust-specific features. As long as modular code structure, clear specifications, thorough tests, and partial formal proofs remain in place, we can translate and move the whole ecosystem to the next language with AI.

<div class="notice--info" markdown="1">
**Sidebar: A One-Day AI-Driven Improvement Cycle (Example from `SparseIR.jl` v2.5.0)**

An example from December 30, 2026 shows how short the cycle from spotting an external user bottleneck to fixing, testing, releasing, and notifying users has become with AI.

In an MIT group's paper on the Usadel equation ([`arXiv:2612.27507`](https://arxiv.org/abs/2612.27507)), I saw they used [`SparseIR.jl`](https://github.com/SpM-lab/SparseIR.jl) v1.1.4 and reported about 100 seconds for high-precision IR basis initialization. Re-measuring their 60-basis case on one thread of an Apple M5 Max gave ~17 seconds on v1.1.4, ~0.7 seconds on v1.2.1, and ~0.06 seconds on v2.4.0. Because v1.1.4 and v2.4.0 switch internal precision at different thresholds, the ~270x ratio is not a same-precision comparison. In another setting where both use double-double precision, v2.4.0 is still about 95x faster.

Checking why [`Usadel.jl`](https://github.com/qnngroup/Usadel.jl) had stayed on v1 showed that an internal `matrix_svd` API had been removed in v2. That same day, we added public `fit_matrix(sampling)` and `size(basis.u, 1)` support, updated tests and the [v1-to-v2 migration guide](https://spm-lab.github.io/SparseIR.jl/stable/migration/), merged [Issue #187](https://github.com/SpM-lab/SparseIR.jl/issues/187) / [PR #188](https://github.com/SpM-lab/SparseIR.jl/pull/188), and [released v2.5.0](https://github.com/SpM-lab/SparseIR.jl/releases/tag/v2.5.0). We then emailed the authors the new timings and migration steps (whether they migrate is unconfirmed).
</div>
