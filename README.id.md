[English](README.md) | **Bahasa Indonesia**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/banner-kit-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/banner-kit-light.svg">
  <img src="docs/assets/banner-kit-light.svg" alt="agent-config-kit: pagar pengaman yang benar-benar menolak dengan exit non-nol, untuk Claude Code. Maskot landak memegang perisai.">
</picture>

# agent-config-kit

[![Self Test](https://github.com/adhibuchori/agent-config-kit/actions/workflows/self-test.yml/badge.svg)](https://github.com/adhibuchori/agent-config-kit/actions/workflows/self-test.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-4f46e5)](LICENSE)
[![Version](https://img.shields.io/github/v/release/adhibuchori/agent-config-kit?label=version&color=4f46e5)](CHANGELOG.md)

Kumpulan plugin Claude Code yang mencegah agen AI melakukan hal yang akan Anda sesali: force-push
ke `main`, menghapus `src/`, membaca `.env` ke dalam percakapan, atau menulis ke database produksi.
Penjaganya berupa hook yang sungguh menolak (exit code 2), bukan sekadar saran di prompt. Di
sekelilingnya, kit ini memasang aturan, skrip pemeriksa, dan CI pull request yang dibutuhkan stack
Anda, sehingga agen bekerja seperti tim Anda bekerja: rencana, review, commit, buka PR, merge.

> [!TIP]
> **Singkatnya.** Tambahkan marketplace, pasang `agent-core` beserta plugin untuk stack Anda, lalu
> jalankan `/<plugin>:setup` di repo Anda. Setup menampilkan setiap file yang akan ditulis dan baru
> menulis setelah Anda membalas **go**. Sejak itu, perintah berbahaya ditolak beserta alasannya,
> file `.env` dan penulisan ke produksi tetap terkunci sampai *Anda sendiri* membukanya, dan
> `/agent-core:help` memberi tahu perintah apa yang berikutnya. Guard berjalan di mesin Anda dan
> tidak pernah memakai jaringan; hanya perintah yang Anda mulai sendiri (langkah GitHub dan deploy,
> pemindaian React Doctor) yang online.

<!-- The maker of this kit, by its public name and site: the one exception to the rule against product
     names and hostnames in CONTRIBUTING.md. -->

Dibuat oleh [Serenity Code](https://serenitycode.tech/id). Kami membuat aplikasi dan AI agent untuk
bisnis Anda, dan membuka kelas gratis untuk developer.
[Halaman tentang kit ini](https://serenitycode.tech/id/kit) memperlihatkan cara kerjanya, beserta
angka yang kami ukur.

## Daftar isi

- [Mengapa kit ini ada](#mengapa-kit-ini-ada)
- [Lihat cara kerjanya](#lihat-cara-kerjanya)
- [Untuk siapa kit ini](#untuk-siapa-kit-ini)
- [Pilih plugin Anda](#pilih-plugin-anda)
- [Mulai cepat](#mulai-cepat)
- [Sehari bekerja dengan kit ini](#sehari-bekerja-dengan-kit-ini)
- [Apa saja yang dipasang](#apa-saja-yang-dipasang)
- [Bagaimana bagian-bagiannya saling terhubung](#bagaimana-bagian-bagiannya-saling-terhubung)
- [Cakupan aturan](#cakupan-aturan)
- [Semua isi kit](#semua-isi-kit)
- [Konfigurasi](#konfigurasi)
- [Apa yang diblokir, dan cara mematikannya](#apa-yang-diblokir-dan-cara-mematikannya)
- [Membuka kunci .env dan database produksi](#membuka-kunci-env-dan-database-produksi)
- [Penyiapan untuk tim](#penyiapan-untuk-tim)
- [Agent lain](#agent-lain)
- [Cocok dipakai bersama: RTK dan Ponytail](#cocok-dipakai-bersama-rtk-dan-ponytail)
- [CI/CD sekilas](#cicd-sekilas)
- [CI: workflow yang dapat dipakai ulang](#ci-workflow-yang-dapat-dipakai-ulang)
- [Model keamanan](#model-keamanan)
- [Biaya dan beban tambahan](#biaya-dan-beban-tambahan)
- [Keterbatasan](#keterbatasan)
- [Contoh jadi: repo template](#contoh-jadi-repo-template)
- [Upgrade dan uninstall](#upgrade-dan-uninstall)
- [Penomoran versi](#penomoran-versi)
- [FAQ dan pemecahan masalah](#faq-dan-pemecahan-masalah)
- [Peta jalan dan di luar cakupan](#peta-jalan-dan-di-luar-cakupan)
- [Kontribusi, keamanan, dan lisensi](#kontribusi-keamanan-dan-lisensi)

## Mengapa kit ini ada

Instruksi di `CLAUDE.md` hanyalah permintaan. Hook yang keluar dengan exit 2 adalah tembok. Setiap
cerita di bawah adalah jenis kegagalan yang nyata, apa yang dilakukan kit terhadapnya, dan bagian
mana yang menanganinya.

1. **Agen melakukan force-push ke `main`.**
   *Masalahnya:* rebase berantakan, agen "memperbaikinya" dengan `git push --force origin main`, dan
   commit milik rekan setim hilang.
   *Solusinya:* branch yang dilindungi ditolak lewat refspec, `--all`, `--mirror`, maupun branch
   yang sedang aktif, baik dari shell maupun dari tool MCP GitHub. Perubahan masuk ke `main` lewat
   pull request.
   *Ditangani oleh:* [safety-check](docs/agent-core/safety-check.md),
   [mcp-guard](docs/agent-core/mcp-guard.md), aturan `deny` yang dipasang
   [setup](docs/agent-core/setup.md).

2. **Rahasia masuk ke transkrip.**
   *Masalahnya:* "coba saya cek konfigurasinya" berubah menjadi `cat .env.production`, dan API key
   Anda kini ada di log percakapan, di layar orang lain, dan di laporan bug.
   *Solusinya:* tidak ada perintah shell yang boleh membaca atau menulis file `.env*` asli, lewat jalur
   apa pun yang bisa dibaca analyzer. Claude melihat daftar key lewat helper yang menyamarkan setiap
   rahasia, dan baru boleh mengubah nilai setelah Anda sendiri membuka kunci `env`.
   *Ditangani oleh:* [safety-check](docs/agent-core/safety-check.md), [unlock](docs/unlock.md),
   sandbox Bash yang bisa diaktifkan oleh setup.

3. **Agen menulis ke produksi.**
   *Masalahnya:* `DELETE` untuk "bersih-bersih sebentar" berjalan ke database produksi lewat tool MCP.
   *Solusinya:* satu pernyataan baca-saja boleh lewat; setiap penulisan menunggu sampai Anda
   menjalankan `! bun unlock db`, dan kuncinya menutup sendiri setelah 15 menit.
   *Ditangani oleh:* [db-guard](docs/agent-core/db-guard.md), [unlock](docs/unlock.md).

4. **Aturan di `CLAUDE.md` diabaikan.**
   *Masalahnya:* file itu bilang "jangan ubah kode hasil generator dengan tangan" dan "jangan lewati
   hook pre-commit", dan setelah sesi panjang agen melanggar keduanya.
   *Solusinya:* aturan yang penting ditegakkan di tempat agen tidak bisa berdebat: guard menolak
   editnya, dan `--no-verify` ditolak. Aturan lainnya hanya dimuat saat file yang cocok dibuka,
   sehingga `CLAUDE.md` tetap cukup pendek untuk benar-benar dibaca.
   *Ditangani oleh:* [generated-guard](docs/agent-fe-nextjs/generated-guard.md),
   [migration-guard](docs/agent-be-hono/migration-guard.md),
   [safety-check](docs/agent-core/safety-check.md), aturan di `.claude/rules/`.

5. **YAML CI yang disalin ke banyak repo mulai berbeda-beda.**
   *Masalahnya:* setiap repo punya salinan quality gate sendiri; satu perbaikan hanya masuk ke tiga
   repo, dan tidak ada yang tahu repo mana yang masih melewatkan pemindaian rahasia.
   *Solusinya:* setiap repo memanggil satu reusable workflow yang di-pin ke satu commit, dan
   `/<plugin>:sync --check` melaporkan file mana pun yang sudah bergeser dari hasil setup.
   *Ditangani oleh:* [CI: workflow yang dapat dipakai ulang](#ci-workflow-yang-dapat-dipakai-ulang),
   [sync](docs/agent-core/sync.md).

6. **Agen menghapus pekerjaan orang lain.**
   *Masalahnya:* dua sesi berbagi satu checkout; salah satunya menjalankan `git reset --hard` atau
   `git stash`, atau `rm -rf src` supaya "mulai bersih".
   *Solusinya:* perintah yang menghapus pekerjaan yang belum di-commit atau path yang dilindungi
   ditolak, dan setelah setiap commit Claude diperlihatkan file apa saja yang benar-benar ikut.
   *Ditangani oleh:* [safety-check](docs/agent-core/safety-check.md),
   [post-commit](docs/agent-core/post-commit.md), [/agent-core:commit](docs/agent-core/commit.md).

<details>
<summary><strong>Sebelum dan sesudah: lima menit yang sama, tanpa dan dengan kit</strong></summary>

### Tanpa kit

```text
Anda:    Deploy gagal, tolong perbaiki env-nya lalu push.
Claude:  Saya lihat dulu file env-nya.           $ cat .env.production      ← rahasia kini ada di chat
Claude:  DATABASE_URL salah. Saya perbaiki.      $ sed -i … .env.production
Claude:  Saya push perbaikannya.                 $ git push --force origin main
         (commit rekan setim dari sepuluh menit lalu hilang)
```

### Dengan kit

```text
Anda:    Deploy gagal, tolong perbaiki env-nya lalu push.
Claude:  $ cat .env.production
         [safety] BLOCKED: .env.production holds secrets … List its keys with
         `bash scripts/env/show.sh .env.production` (secret values masked).
Claude:  $ bash scripts/env/show.sh .env.production
         DATABASE_URL=post…(58 chars)  … DATABASE_URL masih mengarah ke host lama.
         File ini terkunci; tolong jalankan: ! bun unlock env
Anda:    ! bun unlock env
Claude:  $ printf '%s' "$NEW_URL" | bash scripts/env/set.sh .env.production DATABASE_URL
Claude:  Saya push branch kerja lalu buka PR: /agent-core:create-pr
```

Pesan penolakan di atas adalah pesan asli dari hook (dipersingkat dengan `…`, dan tetap dalam bahasa
Inggris seperti aslinya); baris di sekitarnya menunjukkan di mana pesan itu muncul dalam sesi.

</details>

## Lihat cara kerjanya

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/demo-blocked-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/demo-blocked-light.svg">
  <img src="docs/assets/demo-blocked-light.svg" alt="Perintah yang diblokir: di terminal, agen menjalankan git push --force origin main dan hook safety-check memblokirnya dengan exit 2 (force-push ke branch yang dilindungi); lalu git status diizinkan dengan exit 0.">
</picture>

Inilah balasan asli dari hook, direkam di repo yang sudah di-setup dengan agent-fe-nextjs. Claude
Code memberikan panggilan tool ke hook sebagai JSON; hook menjawab dengan exit code 2 dan alasan di
stderr, yang kemudian dibaca dan ditindaklanjuti oleh Claude:

```text
tool call  Bash  {"command": "git push --force origin main"}
exit 2     [safety] BLOCKED: pushing to a protected branch (dev/prod/main/master) is not allowed.
           Push your work branch and open a PR; when a release needs this push, the user runs it
           with `!`.

tool call  Bash  {"command": "git status"}
exit 0     (tidak ada apa-apa: perintahnya berjalan)
```

Anda bisa mengulanginya dari clone repo ini dengan satu baris; halaman setiap hook punya potongan
[Check it yourself](docs/agent-core/safety-check.md#check-it-yourself) sendiri.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hook-flow-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/hook-flow-light.svg">
  <img src="docs/assets/hook-flow-light.svg" alt="Cara hook memutuskan: landak memeriksa setiap perintah. git push --force origin main diblokir dengan exit code 2 dan agen diberi tahu alasannya; git status diizinkan dengan exit code 0.">
</picture>

```mermaid
sequenceDiagram
    accTitle: Hook memblokir sebuah perintah
    accDescr: Claude meminta Claude Code menjalankan git push --force origin main. Claude Code lebih dulu menjalankan hook safety-check dengan panggilan tool sebagai JSON. Hook keluar dengan exit 2 beserta alasannya, sehingga perintah tidak pernah berjalan dan Claude membaca alasannya. Claude lalu mem-push branch kerja, yang diizinkan hook dengan exit 0.
    participant C as Claude
    participant CC as Claude Code
    participant H as hook safety-check
    participant S as Shell
    C->>CC: Bash: git push --force origin main
    CC->>H: JSON lewat stdin
    H-->>CC: exit 2 + alasan di stderr
    CC-->>C: diblokir, beserta alasannya
    Note over S: push tidak pernah berjalan
    C->>CC: Bash: git push -u origin internal/fix
    CC->>H: JSON lewat stdin
    H-->>CC: exit 0
    CC->>S: menjalankan perintah
```

Ilustrasinya beranimasi (landak berkedip, perintah seolah diketik). Jika sistem Anda meminta
gerakan dikurangi (reduced motion), yang tampil adalah gambar diam.

## Untuk siapa kit ini

**Cocok jika Anda:**

- memakai Claude Code (CLI atau ekstensi IDE) di repositori sungguhan, sendiri atau bersama tim;
- membangun dengan salah satu stack yang didukung: aplikasi Next.js, situs Next.js statis, API Bun +
  Hono + Drizzle, layanan FastAPI + LLM, situs dokumentasi Nextra, atau aplikasi iOS SwiftUI; atau
  mencoba stack eksperimental (0.x, nama dan aturannya masih bisa berubah): API Go + net/http + sqlc
  atau API Rust + Axum + sqlx;
- menginginkan penolakan yang bisa dipercaya, dan setup yang bisa Anda baca sebelum ia menulis apa pun.

**Tidak cocok jika Anda:**

- hanya memakai Claude di claude.ai atau Cowork: keduanya tidak memasang plugin yang punya folder
  `bin/`, sedangkan agent-core membutuhkan `bin/` untuk setup;
- menginginkan batas keamanan terhadap agen yang berniat jahat: hook membaca teks perintah dan
  berfungsi sebagai pagar pengaman terhadap kekeliruan dan instruksi yang disusupkan (lihat
  [Model keamanan](#model-keamanan));
- membutuhkan stack yang belum dicakup kit ini (lihat [.out-of-scope](.out-of-scope/README.md) untuk
  hal yang sengaja tidak dikerjakan, dan buka issue fitur untuk sisanya).

## Pilih plugin Anda

Setiap repo mendapat **agent-core** ditambah **satu** plugin stack. Dua add-on bersifat opsional.

```mermaid
flowchart TD
    accTitle: Plugin mana yang dipasang
    accDescr: Mulai dari jenis repo Anda. Aplikasi web Next.js dengan API memakai agent-fe-nextjs. Situs company profile atau landing page memakai agent-fe-nextjs-static. API Bun, Hono, dan Drizzle memakai agent-be-hono. Layanan FastAPI dengan penyedia LLM memakai agent-ai-fastapi. Situs dokumentasi Nextra memakai agent-docs-nextra. Aplikasi iOS SwiftUI memakai agent-ios-swiftui. Eksperimental: API Go dengan net/http dan sqlc memakai agent-be-go, dan API Rust dengan Axum dan sqlx memakai agent-be-axum. Selain itu cukup agent-core. Tambahkan agent-fe-threejs untuk scene 3D dan agent-deploy untuk pemeriksaan deploy.
    Q{Repo ini apa?}
    Q -->|Aplikasi web Next.js dengan API| FE[agent-fe-nextjs]
    Q -->|Company profile atau landing page| ST[agent-fe-nextjs-static]
    Q -->|API Bun + Hono + Drizzle| BE[agent-be-hono]
    Q -->|Layanan FastAPI dengan penyedia LLM| AI[agent-ai-fastapi]
    Q -->|Situs dokumentasi Nextra| DOCS[agent-docs-nextra]
    Q -->|API Go + net/http + sqlc, eksperimental| GO[agent-be-go]
    Q -->|API Rust + Axum + sqlx, eksperimental| RS[agent-be-axum]
    Q -->|Aplikasi iOS SwiftUI| IOS[agent-ios-swiftui]
    Q -->|Yang lain| CORE[agent-core saja]
    X([Opsional, di samping plugin stack mana pun]) -.->|scene 3D| TJ[+ agent-fe-threejs]
    X -.->|cek deploy| DEP[+ agent-deploy]
```

| Plugin | Untuk | Tambahan di atas agent-core |
| --- | --- | --- |
| [agent-core](plugins/agent-core/README.md) | setiap repo (wajib) | 7 hook dan satu pengingat setup, 17 perintah, 3 agen, mesin setup |
| [agent-fe-nextjs](plugins/agent-fe-nextjs/README.md) | aplikasi Next.js dengan klien API hasil generator | generated-guard, 5 perintah, 3 agen, 2 skill |
| [agent-fe-nextjs-static](plugins/agent-fe-nextjs-static/README.md) | company profile, landing page | 6 perintah, 3 agen, 11 pemeriksaan situs |
| [agent-be-hono](plugins/agent-be-hono/README.md) | API Bun + Hono + Drizzle | migration-guard, reviewer, gate backend |
| [agent-ai-fastapi](plugins/agent-ai-fastapi/README.md) | FastAPI + penyedia LLM, uv | migration-guard, reviewer layanan AI |
| [agent-docs-nextra](plugins/agent-docs-nextra/README.md) | situs dokumentasi Nextra | generated-guard, reviewer keamanan dan SEO |
| [agent-be-go](plugins/agent-be-go/README.md) | eksperimental: API Go + net/http + sqlc | migration-guard (append-only), generated-guard, reviewer, 2 skill |
| [agent-be-axum](plugins/agent-be-axum/README.md) | eksperimental: API Rust + Axum + sqlx | migration-guard (append-only), generated-guard, reviewer, 2 skill |
| [agent-ios-swiftui](plugins/agent-ios-swiftui/README.md) | aplikasi iOS SwiftUI | generated-guard, 3 perintah, 2 agen, 2 skill |
| [agent-fe-threejs](plugins/agent-fe-threejs/README.md) | add-on: three.js / React Three Fiber | aturan 3D dan pemeriksaan anggaran aset |
| [agent-deploy](plugins/agent-deploy/README.md) | add-on: host mana pun | smoke test deploy dari luar, promosi cadangan |

## Mulai cepat

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/install-flow-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/install-flow-light.svg">
  <img src="docs/assets/install-flow-light.svg" alt="Pasang dalam tiga langkah: 1 /plugin marketplace add adhibuchori/agent-config-kit, 2 /plugin install agent-core dan satu plugin stack, 3 jalankan /<plugin>:setup, yang menampilkan dry run sebelum menerapkan apa pun.">
</picture>

<!-- install:start -->
1. **Tambahkan marketplace** (sekali per mesin). Di terminal:

   ```bash
   claude plugin marketplace add adhibuchori/agent-config-kit
   ```

   Di dalam Claude Code, `/plugin marketplace add adhibuchori/agent-config-kit` melakukan hal yang
   sama.

2. **Pasang agent-core dan satu plugin stack.** Di dalam Claude Code:

   ```text
   /plugin install agent-core@agent-config-kit
   /plugin install agent-fe-nextjs@agent-config-kit
   ```

   Ganti `agent-fe-nextjs` dengan plugin stack yang cocok untuk repo Anda. Memasang plugin stack
   juga memasang agent-core, karena setiap plugin stack bergantung padanya. Jika perintah barunya
   tidak muncul, mulai ulang Claude Code.

3. **Jalankan setup di repo Anda**, untuk plugin stack yang Anda pasang:

   ```text
   /agent-fe-nextjs:setup
   ```

   Setup mengajukan beberapa pertanyaan, satu per satu, masing-masing dengan jawaban yang
   disarankan. Lalu setup menampilkan dry run dari setiap file yang akan ditulis, dan baru menulis
   setelah Anda membalas **go**. Commit file-file barunya bersama `.claude/agent-config-kit.lock`:
   lock itulah yang menyalakan hook untuk semua orang yang meng-clone repo.

**Pembaruan** baru sampai ke Anda saat versi sebuah plugin dinaikkan. Jalankan
`claude plugin marketplace update agent-config-kit`, lalu
`claude plugin update <plugin>@agent-config-kit`, mulai ulang Claude Code, dan jalankan
`/<plugin>:sync` di setiap repo.
<!-- install:end -->

### Lite atau full

Pertanyaan pertama setup adalah **profil**.

| Profil | Yang dipasang setup | Teks repo yang ditambahkan ke setiap sesi |
| --- | --- | --- |
| **lite** (disarankan) | Izin, helper `.env` dan unlock, pemeriksaan kesiapan pull request, dan satu blok `CLAUDE.md` yang pendek. Guard berjalan; tidak ada lagi yang dimuat. | sekitar 630 token |
| **full** | Semua yang ada di halaman ini: aturan, jebakan, skrip pemeriksaan dan gate, konfigurasi lint, pemanggil CI, serta starter `CLAUDE.md`, `AGENTS.md`, dan `SSOT.md`. | sekitar 5.270 token, dan bertambah saat aturan dimuat |

Guard tidak memakan token sampai ia menolak sebuah perintah. Mulailah dengan lite kalau repo sudah
punya konvensi sendiri atau Anda hanya menginginkan guard, lalu naikkan setelah melihat draf dengan
`/<plugin>:sync --answer profile=full`. Repo yang di-setup sebelum pertanyaan ini ada dihitung sebagai
full. Angkanya hasil pengukuran: [Biaya dan beban tambahan](#biaya-dan-beban-tambahan).

**Yang akan Anda lihat.** Draf setup untuk aplikasi Next.js kecil diawali seperti ini (keluaran
asli, dipersingkat dengan `…`):

```text
agent-setup plan · agent-fe-nextjs 1.6.0 + agent-core 1.6.0 · project .
  create   .claude/rules/web/security.md
  …
  create   .claude/settings.json                   +$schema, +16 permissions.allow, +7 permissions.ask, +14 permissions.deny, +sandbox.enabled, …
  block    .gitignore                              agent-config-kit block (16 lines) (new file)
  block    CLAUDE.md                               ## Agent config kit (appended)
  alias    package.json                            scripts.unlock = "bash scripts/ops/unlock.sh"
  by-hand  tsconfig.json                           add what …/_kit/snippets/tsconfig.scripts.jsonc holds; the engine does not merge this format
  lock     .claude/agent-config-kit.lock           written last; turns the hooks on
digest sha256:88d0be39…
```

Setelah **go**, `/agent-fe-nextjs:sync --check` diakhiri dengan `result: in sync (0 findings; exit 0)`.

Sejak 1.0.1, plugin stack mem-pin quality gate reusable ke commit rilis v1.0.0, jadi setup ikut
memasang pemanggil CI. Pemanggil yang masih memakai placeholder rilis ditahan lewat baris `warn`,
alih-alih workflow yang pasti gagal; `/<plugin>:sync` berikutnya memasangnya. Lihat [CI: workflow yang dapat dipakai ulang](#ci-workflow-yang-dapat-dipakai-ulang).

## Sehari bekerja dengan kit ini

`/agent-core:help` menampilkan alur ini kapan saja. Setiap langkah menyebutkan perintah dan hook yang
membantu di sana.

```mermaid
flowchart LR
    accTitle: Sehari bekerja dengan kit ini
    accDescr: Buat rencana dengan /agent-core:plan, tulis kode sementara post-edit memformat setiap file dan para guard mengawasi setiap perintah, review dengan /agent-core:review, commit dengan /agent-core:commit sementara post-commit melaporkan apa yang masuk, buka pull request dengan /agent-core:create-pr tempat quality gate berjalan di CI, lalu merge dengan /agent-core:merge-pr.
    P[Rencana<br/>/agent-core:plan] --> C[Kode<br/>post-edit memformat dan lint<br/>guard mengawasi setiap perintah]
    C --> R[Review<br/>/agent-core:review]
    R --> K[Commit<br/>/agent-core:commit<br/>post-commit melapor]
    K --> PR[Pull request<br/>/agent-core:create-pr<br/>quality gate di CI]
    PR --> M[Merge<br/>/agent-core:merge-pr]
    R -. sekali jalan .-> SH["/agent-core:ship"]
    SH -.-> PR
```

| Langkah | Anda menjalankan | Yang membantu dengan sendirinya |
| --- | --- | --- |
| Rencana | `/agent-core:plan add password reset` (atau perencana stack seperti `/agent-fe-nextjs:plan-fullstack`) | aturan stack dimuat saat rencana membaca file yang cocok |
| Kode | tidak ada: cukup minta | [post-edit](docs/agent-core/post-edit.md) memformat dan me-lint setiap file yang ditulis; [safety-check](docs/agent-core/safety-check.md) dan guard lain menolak yang tidak boleh berjalan |
| Review | `/agent-core:review` | reviewer stack dan [security-guard](docs/agent-core/security-guard.md) melapor berdasarkan tingkat keparahan |
| Commit | `/agent-core:commit`, lalu `git commit -- <paths>` | gate pre-commit menjalankan `scripts/check/gates.sh --hook`; [post-commit](docs/agent-core/post-commit.md) menunjukkan apa yang masuk |
| PR | `/agent-core:create-pr` | quality gate reusable berjalan di pull request |
| Merge | `/agent-core:merge-pr 42` | `scripts/ops/pr-ready.sh` memeriksa kesiapan lebih dulu |
| Debug | `/agent-core:rca <gejala>` atau `/debug <gejala>` | [prompt-intent](docs/agent-core/prompt-intent.md) mengarahkan `/debug` ke perintah yang dimulai dari reproduksi |

## Apa saja yang dipasang

Ada dua tempat yang berubah: Claude Code Anda mendapat plugin-pluginnya, dan repo Anda mendapat
file yang ditulis setup. Berikut sisi repo untuk agent-core + agent-fe-nextjs (stack lain berbeda
di file khusus stack-nya):

```text
repo-anda/
├── CLAUDE.md                     milik Anda; setup menambahkan satu blok "## Agent config kit" (sekitar 25 baris)
├── AGENTS.md, SSOT.md            dibuat hanya jika belum ada (aturan bernomor; fakta tentang codebase)
├── .gitignore                    milik Anda; setup menambahkan satu blok terkelola (.claude/state/, file env, …)
├── package.json                  milik Anda; setup hanya menambahkan script yang belum ada, seperti "unlock"
├── docs/unlock.md                cara Anda membuka .env dan penulisan database
├── .mcp.json                     server MCP yang di-pin, jika Anda menjawab mcp=yes (dibuat sekali, lalu milik Anda)
├── .gitleaks.toml                allowlist sempit untuk pemindaian rahasia (dibuat sekali, lalu milik Anda)
├── .claude/
│   ├── agent-config-kit.lock     catatan apa yang ditulis setup; keberadaannya menyalakan hook
│   ├── settings.json             izin (allow, ask, deny) dan sandbox Bash, digabung ke milik Anda
│   ├── agent-config.example.json setiap pengaturan hook beserta default-nya; salin ke agent-config.json untuk mengubahnya
│   ├── rules/                    aturan yang dimuat hanya saat Claude mengedit file yang cocok
│   ├── anti-patterns/            satu file per jebakan yang sudah dikenal, plus INDEX.md
│   ├── docs/                     checklist review, standar, dan alasan di balik konfigurasi lint
│   ├── mcp/*.example.json        server MCP yang jarang dipakai, dimuat untuk satu sesi saat perlu
│   └── *.example.md              catatan ops, database, dan runner CI untuk diisi
├── scripts/
│   ├── check/                    gate: gates.sh menjalankan apa yang disebut gates.list
│   ├── ops/                      unlock.sh (Anda yang menjalankan) dan pr-ready.sh (kesiapan merge)
│   └── env/                      show.sh (daftar tersamar) dan set.sh (menulis hanya saat terbuka)
├── .github/workflows/            CI khusus pull request: pemanggil quality gate, CodeQL, dependency review,
│                                 lint workflow; opsional: review AI, React Doctor, pemanggil deploy dan strip
├── .github/CODEOWNERS            siapa yang me-review CI, guardrail, dan apa yang sampai ke produksi (lalu milik Anda)
├── .husky/pre-commit             menjalankan gate pada file yang di-stage
└── oxlint.json, knip.ts, …       konfigurasi lint dan dead code, dibuat sekali lalu jadi milik Anda
```

Hook-nya sendiri **tidak** disalin ke repo Anda: hook berjalan dari plugin yang terpasang, sehingga
pembaruan plugin ikut memperbarui hook. Setiap berkas dari setiap plugin, satu per satu, ada di
[Setiap berkas yang dipasang](#setiap-berkas-yang-dipasang).

## Bagaimana bagian-bagiannya saling terhubung

```mermaid
flowchart TB
    accTitle: Cara agent-config-kit tersusun
    accDescr: Marketplace berisi sebelas plugin. agent-core memuat hook, perintah, dan mesin setup. Plugin stack bergantung pada agent-core dan menambahkan hook, perintah, agen, dan template sendiri. Setup memasang template ke repo Anda dan menulis lock. Lock membuat repo ikut serta, yang menyalakan hook. Sync membandingkan repo dengan lock. Di CI, pemanggil quality gate di repo menjalankan reusable workflow dari repositori ini, di-pin ke satu commit.
    subgraph KIT[marketplace agent-config-kit]
        CORE[agent-core<br/>hook, perintah, mesin setup]
        STACK[plugin stack<br/>hook, perintah, agen, template]
        STACK -->|"bergantung pada"| CORE
        GATE[reusable workflow<br/>.github/workflows]
    end
    subgraph REPO[repo Anda]
        FILES[file terpasang<br/>settings, aturan, pemeriksa, pemanggil CI]
        LOCK[.claude/agent-config-kit.lock]
    end
    CORE -->|"/plugin:setup menulis"| FILES
    STACK -->|"template"| FILES
    CORE -->|"ditulis terakhir"| LOCK
    LOCK -->|"ikut serta: hook berjalan"| CORE
    LOCK -->|"/plugin:sync --check membandingkan"| FILES
    FILES -->|"pull request memanggil, di-pin dengan SHA"| GATE
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/layers-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/layers-light.svg">
  <img src="docs/assets/layers-light.svg" alt="Lima lapisan, masing-masing satu tugas: 1 Router (CLAUDE.md), 2 Guardrail (AGENTS.md), 3 Contract (SSOT.md), 4 Machine (hook, aturan, dan perintah di .claude/), 5 Gate (pemeriksaan CI di .github/).">
</picture>

Setiap lapisan punya satu tugas. `CLAUDE.md` mengarahkan (sengaja pendek), `AGENTS.md` memuat aturan
bernomor yang bisa dikutip saat review, `SSOT.md` memuat fakta tentang codebase, lapisan mesin
menegakkan (dengan plugin, hook tinggal di plugin dan aturan di `.claude/rules/`), dan gate
menentukan apa yang boleh di-merge.

## Cakupan aturan

Hook menghentikan segelintir hal yang mahal untuk dibatalkan. Aturan mengurus sisanya: cara kode di
tiap stack ditulis, direview, dites, dan dirilis, dituliskan di tempat Claude membacanya dan diubah
menjadi gate di mana pun mesin bisa memutuskan. Hampir setiap aturan hanya dimuat saat Claude
menyentuh berkas yang diaturnya, jadi seluruh perangkat ini tidak memakan apa-apa sampai dibutuhkan.

### Enkripsi payload: body tersegel dan satu registri endpoint

Modul andalan, dan opsional: jawab `payload-encryption=yes` saat setup agent-fe-nextjs,
agent-be-hono, atau agent-ai-fastapi. Setiap body request dan response yang melintasi batas layanan
lalu dikirim sebagai amplop AES-256-GCM yang terikat pada method, pola rute, status, dan kuncinya,
dalam jendela dua menit; setiap endpoint dideklarasikan di satu registri dengan kebijakannya di
samping path-nya; dan dua pemeriksa menjaga keduanya tetap benar sebelum apa pun di-merge. Frontend,
backend, dan layanan Python memakai format kabel yang sama, dibuktikan dengan satu set vektor uji
bersama. [Panduan lengkapnya](docs/payload-encryption.md) menjelaskan cara memasangnya dan apa yang
tidak dilindunginya.

1. **Sebuah `fetch` tulisan tangan mengirim plaintext melewati transport.**
   *Masalahnya:* satu layar memanggil API langsung, dan body serta jawabannya berjalan tanpa
   enkripsi sementara request lain tersegel; tidak ada yang sadar, karena tetap berfungsi.
   *Perbaikannya:* transport menolak rute yang tidak ada di registri, backend menolak body plaintext
   di rute tersegel (`ENVELOPE_REQUIRED`), dan `check:endpoints` gagal pada `fetch` di luar
   transport dan pada path rute yang diketik di luar registri.
   *Ditangani oleh:* `src/lib/payload/`, registri, `check:endpoints`.
2. **Dua salinan cipher berjalan menjauh.**
   *Masalahnya:* salinan frontend mengubah cara membangun data terautentikasi; tes di kedua repo
   tetap hijau, dan setiap request gagal di browser dengan galat yang tidak menjelaskan apa-apa.
   *Perbaikannya:* setiap salinan membuka ciphertext yang sama yang sudah di-commit dan menolak
   replay yang sama, dan `check:crypto-interop` menyegel dengan satu salinan lalu membuka dengan
   salinan lain saat repo peer ada di samping.
   *Ditangani oleh:* `payload-vectors.json`, `check:crypto-interop`, `test_vectors.py` di Python.
3. **Sakelar debugging ikut ke produksi.**
   *Masalahnya:* seseorang mematikan enkripsi untuk mengejar bug, dan branch-nya ter-merge begitu.
   *Perbaikannya:* sakelar yang di-commit wajib `strict` (`check:endpoints`), setiap layanan menolak
   berjalan dengan `off` di produksi, dan debugging memakai variabel lingkungan di shell Anda sendiri.
   *Ditangani oleh:* `payload.config.json`, `resolveEncryptionMode`, `check:endpoints`.
4. **Request yang tertangkap diputar ulang di rute lain.**
   *Masalahnya:* amplop yang diambil dari log dikirim ke endpoint yang lebih berbahaya.
   *Perbaikannya:* data terautentikasi menyebut method, pola rute, id kunci, dan waktunya, jadi
   amplop tidak terbuka di tempat lain, dan yang lebih tua dari dua menit ditolak sebelum cipher jalan.
   *Ditangani oleh:* `envelope.ts`, `codec.ts` (dan kembarannya di Python).

| Bagian | Fungsinya | Cara pakai | Manfaatnya |
| --- | --- | --- | --- |
| Jawaban setup `payload-encryption` (fe-nextjs, be-hono, ai-fastapi) | Memasang modul; tidak ada yang berubah sampai Anda menjawab yes | `/agent-be-hono:setup`, jawab `yes` | Opsional, dan draft menampilkan setiap berkas lebih dulu |
| `src/lib/payload/` (TypeScript) | Cipher, key ring, kesepakatan kunci browser, sakelar, pencocok endpoint; tes 100% | backend memasang `createPayloadMiddleware`, transport frontend memanggil `createBrowserPayload` | Referensi yang sudah direview, bukan kripto buatan sendiri |
| `src/app/core/payload/` (Python) | Amplop yang sama sebagai middleware ASGI polos; tes 100% cakupan cabang | `app.add_middleware(PayloadMiddleware, …)`, ditambahkan pertama | Layanan Python berbicara format yang sama |
| Registri endpoint dan `generate:endpoints` | Setiap rute beserta kebijakannya; separuh turunan spec dihasilkan otomatis | `bun run generate:endpoints` setelah spec berubah | Setiap rute punya kebijakan yang sudah diputuskan |
| `check:endpoints` | Drift registri, alasan pengecualian, literal rute, `fetch` mentah, sakelar yang di-commit, paritas peer | di `gates.list` | Plaintext tidak bisa menyelinap lewat kode baru |
| `check:crypto-interop` dan `payload-vectors.json` | Membuka vektor bersama, menolak replay, memeriksa silang salinan peer | di `gates.list` | Salinan cipher tidak bisa menjauh tanpa terlihat |
| `.claude/PAYLOAD-CONTRACT.md` dan `rules/common/payload-contract.md` | Kontrak, model ancaman, dan cara memasang; versi ringkasnya dimuat bersama transport | dibaca sesuai kebutuhan | Claude mengikuti kontrak saat mengedit transport |

Lompatan dari browser bukan enkripsi end-to-end: orang yang memakai browser memegang kuncinya. Yang
didapat adalah integritas, ikatan ke rute, ketahanan terhadap replay, dan ciphertext di setiap log dan
berkas HAR; kerahasiaan tetap dibawa TLS, cookie httpOnly, dan proxy di sisi server. Dokumen kontrak
menyatakan ini paling awal.

### Sisa perangkat aturan

| Area | Yang dijaga aturan dan pemeriksa | Di mana |
| --- | --- | --- |
| Komponen dan data | Komponen hanya me-render tanpa logika; tanpa waterfall request; hook dan layar tinggal bersama fiturnya; tiga keadaan di setiap layar; fixture tetap di tes | aturan fe-nextjs, `AGENTS.md` §B, §D, §N; `check:soc`, `check:hooks` |
| Sesi dan galat | Frontend tidak pernah memutuskan otorisasi atau menyimpan sesi; setiap kode galat punya pesan, dan problem dikenali dari `type`-nya, yang dibentuk dari kode di bawah satu base; pesan mentah backend tidak sampai ke layar | `AGENTS.md` §M, `common/error-codes.md`; `check:error-codes` |
| Tipe, kode mati, satu rumah | Tanpa `any`, tanpa asersi ganda, tanpa kode tak terpakai, satu rumah per identifier bersama | aturan inti; `double-assertion.sh`, knip atau vulture, `check:constants` |
| Tes dan cakupan | Batas bawah 100% di lapisan logika, tes di lingkungan CI, mock yang menolak apa yang ditolak klien sungguhan | aturan cakupan; `coverage-policy.mjs`, `ci-env.sh`, `check:mocks` |
| Database | Migrasi dihasilkan, tidak ditulis tangan; setiap foreign key diindeks; transaksi singkat | aturan be-hono dan pipeline; `migrations.sh`, `index-coverage.sh` |
| API dan image | Spec terbangun, di-commit, dan memuat kontrak `Problem` (kode inline, satu base problem type, tidak pernah `about:blank`); image membangun apa yang divalidasi gate | `hono.md`, `common/error-codes.md`; `check:openapi`, `check:dockerfile` |
| UI | Diukur, bukan ditebak; satu komponen per peran; skeleton diukur terhadap layarnya | aturan UI dan skeleton; `check:skeleton-pairs`, `check:responsive` |
| Operasional | Cara guard gagal, unlock, akses server dan break-glass, IP klien di balik CDN, deploy dibuktikan dengan waktu | `OPERATIONS.example.md`, `DATABASE.example.md`, `CI-RUNNERS.example.md` |
| Jebakan yang dikenal | Satu berkas per jebakan yang benar-benar memakan waktu: sesi auth, passkey, pipeline CSS, test runner, alat cakupan | `.claude/anti-patterns/` (34 frontend, 12 backend, 12 situs statis, 9 docs, 6 Python) |

## Semua isi kit

Setiap tabel menjawab tiga hal untuk tiap bagian: apa fungsinya, cara memakainya, dan mengapa
berguna. Setiap nama menaut ke halamannya (dalam bahasa Inggris). Daftar lengkap yang dihasilkan
otomatis ada di akhir bagian ini.

### Hook

| Nama | Fungsinya | Cara memakai | Mengapa berguna |
| --- | --- | --- | --- |
| [safety-check](docs/agent-core/safety-check.md) | Menolak perintah shell yang merusak atau tak bisa dibatalkan, push ke branch yang dilindungi, melewati gate, dan setiap pembacaan shell atas file `.env*` asli | Berjalan sendiri sebelum setiap panggilan `Bash` | Perintah yang akan Anda sesali tidak pernah berjalan |
| [db-guard](docs/agent-core/db-guard.md) | Meloloskan satu pernyataan SQL baca-saja; menahan penulisan sampai Anda membuka `db` | Berjalan sendiri sebelum tool SQL produksi | Tidak ada `DELETE` mendadak di produksi |
| [mcp-guard](docs/agent-core/mcp-guard.md) | Menolak penulisan MCP GitHub ke branch yang dilindungi | Berjalan sendiri sebelum empat tool MCP GitHub | Menutup jalan memutar di luar guard shell |
| [generated-guard](docs/agent-fe-nextjs/generated-guard.md) (fe-nextjs, docs-nextra) | Menolak edit tangan pada keluaran generator | Berjalan sendiri sebelum penulisan file | Perubahan masuk ke sumbernya, bukan ke file yang akan ditimpa generator |
| [migration-guard](docs/agent-be-hono/migration-guard.md) (be-hono, ai-fastapi) | Menolak edit tangan pada migrasi hasil generator | Berjalan sendiri sebelum penulisan file | Database, log migrasi, dan skema tetap selaras |
| [post-edit](docs/agent-core/post-edit.md) | Memformat lalu me-lint setiap file yang ditulis, dengan tool proyek Anda sendiri | Berjalan sendiri setelah penulisan file | Temuan diperbaiki di edit berikutnya, bukan saat commit |
| [post-commit](docs/agent-core/post-commit.md) | Menunjukkan apa yang benar-benar dibawa sebuah commit | Berjalan sendiri setelah commit | Perubahan staged milik sesi lain tidak bisa ikut diam-diam |
| [prompt-intent](docs/agent-core/prompt-intent.md) | Mengarahkan `/debug` ke debugging yang dimulai dari reproduksi | Ketik `/debug <gejala>` | Debugging dimulai dari reproduksi, bukan tebakan |
| [session-start](docs/agent-core/session-start.md) | Membuat zsh milik Claude berperilaku seperti bash untuk glob dan pemisahan kata | Berjalan sendiri saat sesi dimulai | Lebih sedikit kegagalan shell yang membingungkan |
| setup-check (agent-core) | Memberi tahu jika setup belum dijalankan di sini, atau sync belum dijalankan sejak plugin diperbarui | Berjalan sendiri saat sesi dimulai; diam jika semuanya terbaru | Versi plugin baru tidak pernah berjalan dengan file lama |

### Perintah

Ketik di Claude Code. `/agent-core:help` juga mendaftarnya. Perintah yang memasang file, membuat
commit, push, merge, atau mengirim ke GitHub (setup, sync, commit, create-pr, merge-pr,
resolve-pr-review, ship, promote, branch-cleanup, checkpoint, dan dua perintah agent-deploy) hanya
berjalan saat Anda mengetiknya: Claude tidak bisa memulainya sendiri (`disable-model-invocation`).

| Nama | Fungsinya | Cara memakai | Mengapa berguna |
| --- | --- | --- | --- |
| [/&lt;plugin&gt;:setup](docs/agent-core/setup.md) | Memasang izin, aturan, pemeriksa, dan CI milik plugin setelah dry run | `/agent-fe-nextjs:setup` sekali per repo | Plugin tidak bisa membawa ini; Anda melihat setiap penulisan lebih dulu |
| [/&lt;plugin&gt;:sync](docs/agent-core/sync.md) | Melaporkan pergeseran (`--check`) atau memperbarui file yang tidak Anda ubah | `/agent-fe-nextjs:sync --check` | Setiap repo tetap memakai versi aturan yang sama |
| [/agent-core:help](docs/agent-core/help.md) | Memberi tahu perintah berikutnya | `/agent-core:help` | Tidak perlu menghafal perintah |
| [/agent-core:plan](docs/agent-core/plan.md) | Menulis rencana sebelum kode dan menunggu persetujuan Anda | `/agent-core:plan add password reset` | Cakupan dan risiko disepakati sebelum kerja dimulai |
| [/agent-core:review](docs/agent-core/review.md) | Me-review perubahan staged atau branch, menurut tingkat keparahan | `/agent-core:review` | Aturan stack diperiksa baris demi baris |
| [/agent-core:commit](docs/agent-core/commit.md) | Menjalankan gate dan menyusun pesan commit | `/agent-core:commit` | Gate yang merah tidak pernah jadi commit |
| [/agent-core:create-pr](docs/agent-core/create-pr.md) | Menyusun PR dari template Anda, lalu membukanya | `/agent-core:create-pr` | PR konsisten, tidak pernah push ke `main` |
| [/agent-core:merge-pr](docs/agent-core/merge-pr.md) | Memeriksa kesiapan, lalu merge dengan merge commit | `/agent-core:merge-pr 42` | Pemeriksaan yang dilewati dan thread terbuka ketahuan |
| [/agent-core:resolve-pr-review](docs/agent-core/resolve-pr-review.md) | Memilah komentar review terhadap aturan Anda dan menjawab masing-masing | `/agent-core:resolve-pr-review 42` | Saran bot yang melanggar aturan Anda ditolak beserta alasannya |
| [/agent-core:ship](docs/agent-core/ship.md) | Review, perbaiki setiap temuan Medium ke atas, commit, dan push sekali jalan | `/agent-core:ship` | Pekerjaan yang selesai meninggalkan mesin dalam keadaan sudah di-review |
| [/agent-core:promote](docs/agent-core/promote.md) | PR ke `dev`, promosi ke `prod`, deploy diverifikasi berdasarkan waktu | `/agent-core:promote` | "Sudah di-merge" tidak tertukar dengan "sudah live" |
| [/agent-core:branch-cleanup](docs/agent-core/branch-cleanup.md) | Menghapus branch yang sudah di-merge setelah Anda konfirmasi | `/agent-core:branch-cleanup` | Remote rapi, tidak ada yang belum di-merge yang hilang |
| [/agent-core:rca](docs/agent-core/rca.md) | Reproduksi, temukan penyebab, perbaiki dengan tes yang gagal tanpa perbaikannya | `/agent-core:rca checkout returns 500` | Perbaikan yang tidak kambuh |
| [/agent-core:check-fix](docs/agent-core/check-fix.md) | Menjalankan gate, memperbaiki tiap kegagalan pada penyebabnya, mengulang sampai hijau | `/agent-core:check-fix` | Gate hijau tanpa temuan yang dibungkam |
| [/agent-core:checkpoint](docs/agent-core/checkpoint.md) | Commit pengaman lokal untuk file sesi ini | `/agent-core:checkpoint before refactor` | Jalan pulang yang murah |
| [/agent-core:checkpoint-summary](docs/agent-core/checkpoint-summary.md) | Ringkasan serah terima sesi | `/agent-core:checkpoint-summary` | Sesi berikutnya mulai dari titik akhir sesi ini |
| [/agent-core:learn-session](docs/agent-core/learn-session.md) | Menulis pelajaran ke aturan, pemeriksa, atau anti-pattern | `/agent-core:learn-session` | Jebakan yang sama tidak terulang |
| [/agent-fe-nextjs:a11y-audit](docs/agent-fe-nextjs/a11y-audit.md) | Audit aksesibilitas file `.tsx` | `/agent-fe-nextjs:a11y-audit src/` | Nama aksesibel, alt text, dan gaya fokus yang hilang ketahuan sebelum rilis |
| [/agent-fe-nextjs:review-soc](docs/agent-fe-nextjs/review-soc.md) | Memindahkan logika keluar dari komponen, berdasarkan temuan gate | `/agent-fe-nextjs:review-soc` | Komponen tetap mudah diubah |
| [/agent-fe-nextjs:plan-fullstack](docs/agent-fe-nextjs/plan-fullstack.md) | Merencanakan lintas frontend dan API-nya | `/agent-fe-nextjs:plan-fullstack invites` | Perubahan kontrak direncanakan, bukan ditemukan belakangan |
| [/agent-fe-nextjs-static:review](docs/agent-fe-nextjs-static/review.md) | Review situs statis: keamanan export, SEO, a11y, CWV, header | `/agent-fe-nextjs-static:review` | Menangkap yang terlewat oleh review aplikasi |
| [/agent-fe-nextjs-static:a11y-audit](docs/agent-fe-nextjs-static/a11y-audit.md) | Halaman hasil build di browser sungguhan | `/agent-fe-nextjs-static:a11y-audit` | Menguji apa yang diterima pengunjung |
| [/agent-fe-nextjs-static:seo-audit](docs/agent-fe-nextjs-static/seo-audit.md) | Robots, sitemap, canonical, hreflang, gambar share, JSON-LD | `/agent-fe-nextjs-static:seo-audit` | Situs mudah ditemukan dan preview tetap tersembunyi |
| [/agent-fe-nextjs-static:launch-checklist](docs/agent-fe-nextjs-static/launch-checklist.md) | Tabel PASS / FAIL / MANUAL sebelum peluncuran | `/agent-fe-nextjs-static:launch-checklist https://…` | Tidak ada yang terlupa di hari peluncuran |
| [/agent-deploy:verify-deploy](docs/agent-deploy/verify-deploy.md) | Smoke test deploy live dari luar | `/agent-deploy:verify-deploy https://… --pr 42` | Bukti deploy sampai ke produksi |
| [/agent-deploy:promote-deploy](docs/agent-deploy/promote-deploy.md) | Promosi cadangan saat CI tidak bisa berjalan | `/agent-deploy:promote-deploy internal/x` | Produksi tidak basi saat CI mati |

### Agen

Subagen me-review di konteksnya sendiri dan hanya melapor. `/agent-core:review` memilih yang tepat;
Anda juga bisa meminta langsung: "Use the `agent-core:security-guard` subagent on this branch."

| Nama | Fungsinya | Cara memakai | Mengapa berguna |
| --- | --- | --- | --- |
| [agent-core:reviewer](docs/agent-core/reviewer.md) | Memeriksa diff terhadap `AGENTS.md` dan `.claude/rules/` | Lewat `/agent-core:review` jika tidak ada reviewer stack | Temuan yang mengutip aturan, di stack apa pun |
| [agent-core:security-guard](docs/agent-core/security-guard.md) | Rahasia, injeksi, otorisasi, perubahan pada pagar pengaman | Lewat `/agent-core:review`, atau minta langsung | Kemunduran keamanan ditandai sebelum commit |
| [agent-fe-nextjs:reviewer](docs/agent-fe-nextjs/reviewer.md) | Lapisan Next.js, komponen, lapisan data, struktur | Lewat `/agent-core:review` | Aturan `AGENTS.md` Anda diperiksa |
| [agent-fe-nextjs:i18n-guard](docs/agent-fe-nextjs/i18n-guard.md) | Kesetaraan key next-intl dan string yang ditulis langsung | Minta setelah menyentuh katalog | Tidak ada layar yang setengah diterjemahkan |
| [agent-fe-nextjs:seo-validator](docs/agent-fe-nextjs/seo-validator.md) | Metadata, canonical, sitemap, OG, JSON-LD | Minta setelah perubahan metadata | Halaman tetap mudah ditemukan dan dibagikan |
| [agent-fe-nextjs-static:seo-validator](docs/agent-fe-nextjs-static/seo-validator.md) | Hal yang sama untuk situs statis, plus pengindeksan preview | Lewat `/agent-fe-nextjs-static:seo-audit` | Menilai hal yang tidak bisa dinilai skrip |
| [agent-fe-nextjs-static:security-guard](docs/agent-fe-nextjs-static/security-guard.md) | Header host, CSP berbasis hash, formulir, skrip pihak ketiga | Lewat `/agent-fe-nextjs-static:review` | Hosting statis punya jebakannya sendiri |
| [agent-fe-nextjs-static:i18n-guard](docs/agent-fe-nextjs-static/i18n-guard.md) | Routing locale statis dan hreflang | Minta setelah perubahan i18n | Berjalan tanpa middleware |
| [agent-be-hono:reviewer](docs/agent-be-hono/reviewer.md) | Lapisan, kontrak error, query dan indeks | Lewat `/agent-core:review` | Query lambat dan error yang bocor tertangkap saat review |
| [agent-ai-fastapi:ai-reviewer](docs/agent-ai-fastapi/ai-reviewer.md) | Indireksi penyedia, streaming, problem+json, tipe | Lewat `/agent-core:review` | Kesalahan layanan LLM yang tidak terlihat oleh gate |
| [agent-docs-nextra:security-guard](docs/agent-docs-nextra/security-guard.md) | Header, CSP, rahasia di hasil export, HTML mentah | Minta saat konfigurasi berubah | Export publik tidak membocorkan apa pun |
| [agent-docs-nextra:seo-validator](docs/agent-docs-nextra/seo-validator.md) | Metadata halaman, heading, robots, sitemap | Minta saat konten berubah | Dokumentasi tetap mudah dicari |

### Skill

skeleton dimuat sendiri saat percakapan cocok dengan pemicunya. react-doctor hanya berjalan saat
Anda mengetiknya, karena ia bisa mengunduh React Doctor CLI yang di-pin.

| Nama | Fungsinya | Cara memakai | Mengapa berguna |
| --- | --- | --- | --- |
| [agent-fe-nextjs:react-doctor](docs/agent-fe-nextjs/react-doctor.md) | Memindai kode React dengan React Doctor CLI milik proyek Anda, atau mengunduh versi yang di-pin sekali setelah Anda setuju; hasilnya tetap lokal | `/agent-fe-nextjs:react-doctor` | Masalah keamanan, performa, dan a11y ketahuan sebelum commit |
| [agent-fe-nextjs:skeleton](docs/agent-fe-nextjs/skeleton.md) | Membangun skeleton loading dari komponen asli dan mengukurnya | "the skeleton jumps" | Tidak ada pergeseran layout saat data datang |

### Aturan

Aturan adalah file Markdown yang dipasang setup di `.claude/rules/`. Hampir semuanya hanya dimuat
saat Claude membaca atau mengedit file yang cocok, jadi tidak memakan apa-apa di luar itu. Ubah
aturan dengan mengedit filenya (file itu milik Anda; sync melaporkannya sebagai `modified`, dan
`agent-sync own` mempertahankannya).

<details>
<summary><strong>Ke-80 file aturan, per plugin</strong></summary>

| File aturan | Isinya | Dimuat saat Claude menyentuh | Mengapa berguna |
| --- | --- | --- | --- |
| `common/working-agreements.md` (core) | Cara kerja: satu baris per kesepakatan | setiap sesi (di bawah 5 KB) | Koreksi cukup dilakukan sekali |
| `common/folder-shape.md` (core) | Bentuk folder, diperiksa `folder-shape.mjs` | `src/`, `tests/`, `scripts/`, … | Tidak ada folder tempat buang semua |
| `typescript/types.md`, `python/types.md`, `go/types.md`, `rust/types.md`, `swift/types.md` (core) | Tanpa `any` / `Any`, assertion tanpa cek, cast, atau tipe yang dipaksa | `*.ts`, `*.py`, `*.go`, `*.rs`, `*.swift` | Tipe tetap bermakna |
| `typescript/dead-code.md`, `python/dead-code.md`, `go/dead-code.md`, `rust/dead-code.md`, `swift/dead-code.md` (core) | Kode mati, diperiksa knip, vulture, golangci-lint, rustc, atau Periphery | kode dan konfigurasi | Kode tak terpakai tidak menumpuk |
| `web/security.md` (fe-nextjs) | Keamanan frontend | halaman, klien API, lib keamanan | XSS dan URL tak aman tertangkap lebih awal |
| `web/separation-of-concerns.md` (fe-nextjs) | Logika keluar dari komponen (S1–S11) | komponen, hook, lib | Komponen tetap presentasional |
| `web/data-fetching.md` (fe-nextjs) | Tanpa waterfall request | hook, komponen, layout | Layar lebih cepat |
| `web/file-organization.md` (fe-nextjs) | Tempat hook dan komponen | hook, komponen, testing | File mudah ditemukan |
| `web/responsive.md` (fe-nextjs, opsional) | Breakpoint bernama, lebar cair | `*.tsx`, `*.css` | Layar tetap rapi di semua lebar |
| `web/dialog-content.md` (fe-nextjs, opsional) | Setiap dialog punya deskripsi | `*.tsx`, pesan | Pembaca layar mengumumkan dialog |
| `web/skeletons.md` (fe-nextjs, opsional) | Skeleton cocok dengan layarnya | file skeleton | Tanpa pergeseran layout |
| `web/testing.md`, `typescript/coverage.md` (fe-nextjs) | Konvensi tes dan batas cakupan | tes, konfigurasi vitest | Cakupan tidak bisa turun diam-diam |
| `web/ui-conventions.md`, `typescript/conventions.md`, `common/error-codes.md` (fe-nextjs) | Teks UI, gaya TS, pesan kode error | komponen, style, error | UI konsisten dan error yang jujur |
| `web/static-export.md` (static) | Menjaga situs tetap statis | `next.config.*`, middleware, route | Tidak ada yang diam-diam berhenti bekerja di host statis |
| `web/seo.md` (static) | Metadata pencarian dan berbagi | layout, halaman, sitemap, robots | Halaman mudah ditemukan dan dibagikan |
| `web/security.md` (static) | Header di hosting statis, CSP hash | `next.config.*`, `public/_headers`, route | Header yang benar-benar berlaku |
| `web/performance.md` (static) | Core Web Vitals dan anggaran | `*.tsx`, `*.css`, `public/`, font | Muat pertama yang cepat |
| `web/forms-on-static-hosting.md` (static) | Endpoint, honeypot, rate limit | file formulir | Formulir tahan spam dan serverless |
| `web/analytics-consent.md` (static) | Analitik yang meminta persetujuan dulu | layout, file analitik | Patuh aturan privasi sejak awal |
| `web/heavy-hero.md` (static) | Visual berat tanpa halaman lambat | file hero, canvas, video | LCP tetap cepat |
| `web/no-app-machinery.md` (static) | Tanpa provider aplikasi di situs statis | provider, layout | Bundle lebih kecil |
| `web/design-quality.md`, `web/responsive.md`, `typescript/conventions.md` (static) | Desain dan layout situs pemasaran | halaman, komponen, CSS | Situs yang tidak terlihat seperti template |
| `web/i18n.md` (static, opsional) | Routing locale statis dan hreflang | pesan, route locale | Banyak bahasa tanpa middleware |
| `backend/hono.md`, `backend/drizzle.md` (be-hono) | Konvensi Hono + zod-openapi dan Drizzle | app, modul, db | Satu cara menulis route dan query |
| `backend/performance.md`, `backend/testing.md` (be-hono) | Performa query, konvensi tes | modul, db, tes | Query cepat dan tes yang bisa dipercaya |
| `common/error-codes.md`, `common/patterns.md`, `common/testing.md`, `typescript/coverage.md` (be-hono) | Kode error, pola, cakupan | sumber dan tes | Kontrak error yang stabil |
| `backend/fastapi.md`, `backend/providers.md` (ai-fastapi) | Pola FastAPI, lapisan penyedia | api, modul, penyedia | Penyedia LLM bisa ditukar |
| `backend/performance.md`, `backend/testing.md` (ai-fastapi) | Performa async, tes | app, tes | Tidak ada panggilan blocking di kode async |
| `common/coding-style.md`, `common/patterns.md`, `common/testing.md`, `python/coverage.md` (ai-fastapi) | Gaya Python, pola, cakupan | `*.py`, tes, konfigurasi | Python yang konsisten |
| `common/payload-contract.md` (fe-nextjs, be-hono, ai-fastapi, opsional) | Body tersegel, registri endpoint, kunci, penolakan | transport, registri, middleware, `payload.config.json` | Plaintext dan drift tertangkap saat kode ditulis |
| `docs-site/content.md` (docs-nextra) | Konvensi konten dokumentasi | konten, komponen, generator | Halaman yang konsisten |
| `web/3d.md` (fe-threejs) | Gating scene, fallback, reduced motion, pembersihan GPU, anggaran | shader, file 3D dan scene | 3D yang tidak menenggelamkan halaman |
| `web/state-views.md` (fe-nextjs, opsional) | Layar kosong dan gagal menampilkan blok yang dirancang | komponen, halaman, hook | Tidak ada layar buntu |
| `backend/go-service.md` (be-go) | Tata letak dan lapisan, kontrak lebih dulu, server dan middleware, aturan rumah Go | `cmd/`, `internal/`, `api/`, `go.mod` | Satu cara menyusun layanan dan menambah route |
| `backend/testing.md`, `go/coverage.md` (be-go) | Satu tingkat tes terhadap PostgreSQL sungguhan; 100% statement di setiap file tulisan tangan | `*_test.go`, skrip cakupan | Tes membuktikan apa yang benar-benar dilakukan database |
| `backend/go-payload.md` (be-go, opsional) | Kontrak payload di Go: tersegel kecuali dikecualikan, hanya di transport, kunci, sakelar, vektor | `internal/payload/`, middleware payload, `payload.config.json` | Plaintext dan drift tertangkap saat kode ditulis |
| `backend/rust-service.md` (be-axum) | Tata letak, runtime, kualitas kode | `src/**/*.rs`, file Cargo, clippy, rustfmt, dan toolchain | Satu cara menulis route, service, dan repo |
| `backend/testing.md`, `rust/coverage.md` (be-axum) | Tes lewat seam yang dipakai pemanggil; 100% baris dan fungsi per file | `tests/`, `*_tests.rs` | Router, layer, dan database diuji bersama |
| `backend/payload.md` (be-axum, opsional) | Kontrak payload di Rust: tata letak, route dan kebijakan, kunci dan sakelar, penolakan dan tes | `src/payload/`, route payload, `payload.config.json` | Plaintext dan drift tertangkap saat kode ditulis |
| `backend/postgres.md` (be-go, be-axum) | Role dan timeout, pool, migrasi, indeks, query, tipe | `db/`, `migrations/`, `*.sql`, store | Satu cara mengubah skema dan meng-query-nya |
| `ios/swiftui.md` (ios-swiftui) | Composition root, view yang merender modelnya, pengaturan build, privacy manifest | `App/`, `Config/*.xcconfig`, proyek Xcode | View tetap tipis dan build tetap ketat |
| `ios/packages.md` (ios-swiftui) | Target dan import paket logika, klien API, token, pin, log | `Packages/` | Logika diuji dengan `swift test` tanpa simulator |
| `ios/strings.md`, `common/error-codes.md` (ios-swiftui) | Teks dari String Catalog, angka dan tanggal menurut locale, kode error di sisi aplikasi | `*.xcstrings`, layar, fitur, klien API | Tidak ada layar yang menampilkan key, dan setiap kode error punya pesan |
| `ios/testing.md`, `swift/coverage.md` (ios-swiftui) | Swift Testing di dalam paket, UI test dan audit aksesibilitas, cakupan per file | `Tests/`, `UITests/`, `Packages/` | Logika dibuktikan di dalam paket; UI test memeriksa apa yang dilihat orang |
| `ios/payload.md` (ios-swiftui, opsional) | Separuh kontrak payload milik aplikasi: komponennya, pemasangan, kunci dan sakelar, error, vektor | klien API, `payload.config.json` | Plaintext dan drift tertangkap saat kode ditulis |

</details>

Anti-pattern adalah pendamping aturan: satu file pendek per jebakan yang sudah dikenal (gejala,
penyebab, perbaikan, dan tanda bahwa ia kembali), didaftar di `.claude/anti-patterns/INDEX.md`.
`/agent-core:rca` membaca indeks itu lebih dulu dan `/agent-core:learn-session` menambah yang baru.

### Pemeriksa dan gate

Pemeriksa adalah skrip yang dipasang setup di `scripts/check/`. Gate pre-commit
(`.husky/pre-commit` → `bash scripts/check/gates.sh --hook`) dan CI menjalankan yang disebut di
`scripts/check/gates.list`. Jalankan semuanya secara manual dengan `bash scripts/check/gates.sh`.

<details>
<summary><strong>Setiap skrip pemeriksa, per plugin</strong></summary>

| Skrip | Fungsinya | Cara memakai | Mengapa berguna |
| --- | --- | --- | --- |
| `scripts/check/gates.sh` (core) | Menjalankan setiap gate di `gates.list`, satu log per gate, satu tabel di akhir | `bash scripts/check/gates.sh` (`--hook`, `--only`, `--paths`) | Satu perintah untuk "apakah ini sudah siap?" |
| `scripts/check/ai-config.sh` (core) | Anggaran konteks yang selalu dimuat (15.000 byte), rujukan aturan, pin MCP | di `gates.list` | `CLAUDE.md` tetap cukup pendek untuk dibaca |
| `scripts/check/skills.sh` (core) | Memindai skill, perintah, agen, dan hook dengan SkillSpector (di-pin) | berjalan saat bagian itu berubah | Satu baris prompt injection adalah risiko rantai pasok |
| `scripts/check/double-assertion.sh` (core) | Menolak `x as unknown as T` | di `gates.list` | Pemeriksaan tipe compiler tetap menyala |
| `scripts/check/secrets.sh` (core) | Memindai perubahan yang di-stage dengan gitleaks dan `.gitleaks.toml`; gagal bila gitleaks tidak ada, memberi peringatan bila rilisnya bukan pin CI | di `gates.list` (Python: `.pre-commit-config.yaml`) | Sebuah key dihentikan sebelum commit-nya ada, dan pemindai yang hilang tidak pernah terbaca lolos |
| `scripts/check/folder-shape.mjs` (core) | Bentuk folder (SHAPE-1…4) | di `gates.list` | Struktur yang bisa tumbuh |
| `scripts/ops/pr-ready.sh` (core) | Pemeriksaan, mergeability, thread yang belum selesai dalam satu kali baca | `bash scripts/ops/pr-ready.sh 42` | Keputusan merge berdasarkan fakta |
| `scripts/ops/unlock.sh` (core) | Membuka `env` atau `db` selama beberapa menit (hanya Anda) | `! bun unlock env` | Lihat [Membuka kunci](#membuka-kunci-env-dan-database-produksi) |
| `scripts/env/show.sh`, `set.sh`, `envfile.py` (core) | Daftar `.env` tersamar; menulis satu key saat terbuka; parser yang dipakai keduanya | `bash scripts/env/show.sh .env` | Rahasia tidak pernah masuk ke chat |
| `scripts/check/hook-probes.sh`, `hook-probes.tsv` (core) | Mengirim setiap probe ke hook seperti Claude Code melakukannya dan memeriksa setiap kode keluar | `HOOKS_DIR=<dir> bash scripts/check/hook-probes.sh` | Membuktikan guard masih memblokir setelah Anda mengubahnya atau pengaturannya |
| `scripts/sync/workflows.sh` (core) | Mencerminkan perintah buatan Anda dari `_workflow-source/` ke `.claude/commands/` | `bash scripts/sync/workflows.sh --check` | Satu sumber untuk perintah yang Anda tulis sendiri |
| `audit.ts`, `coverage-policy.mjs`, `error-codes.ts`, `error-catch.ts`, `hooks.ts`, `no-reexport.ts`, `soc.ts`, `tailwind-classes.ts` (fe-nextjs) | Audit dependensi, batas cakupan, pesan kode error dan base problem type, error yang ditelan, tempat hook, re-export, logika di komponen, kelas Tailwind kanonik | script paket, misalnya `bun run check:soc` | Masing-masing mengubah satu aturan `AGENTS.md` menjadi gate |
| `i18n.ts`, `i18n-casing.ts`, `dialog-desc.ts`, `responsive.ts`, `skeleton-switch.sh` (fe-nextjs, opsional) | Kesetaraan dan kapitalisasi terjemahan, deskripsi dialog, layout responsif, sakelar preview skeleton | `bun run check:i18n`, … | Hanya dipasang untuk modul yang Anda pakai |
| `static-export.mjs` (static) | Menolak yang rusak atau diam-diam berhenti bekerja saat export | `npm run check:static` | Cepat, sebelum build apa pun |
| `site-audit.mjs` (static) | Menjalankan semua pemeriksaan situs hasil build dalam satu tabel | `npm run check:site` | Gate setelah build |
| `sitemap-robots.mjs`, `metadata.mjs`, `og-image.mjs`, `jsonld.mjs`, `broken-links.mjs` (static) | Robots dan sitemap, metadata per route, kartu share, data terstruktur, tautan | lewat `site-audit.mjs` | SEO dibuktikan pada build sungguhan |
| `security-headers.mjs` (static) | File header host, CSP hash cocok dengan build | lewat `site-audit.mjs` | Header yang berlaku di hosting statis |
| `image-budget.mjs`, `font-budget.mjs`, `bundle-budget.mjs` (static) | Anggaran gambar, font, dan JS/CSS muat pertama | lewat `site-audit.mjs` | Halaman cepat tetap cepat |
| `a11y.mjs`, `serve.mjs` (static) | pa11y-ci atau axe atas halaman hasil build, disajikan lokal | `npm run check:a11y` | Aksesibilitas di browser sungguhan |
| `constants.ts`, `coverage-files.mjs`, `coverage-policy.mjs`, `module-mocks.ts` (be-hono) | Satu rumah per identifier, setiap file dimuat oleh tes, batas cakupan, mock seluruh proses | script paket | Tes yang membuktikan klaimnya |
| `migrations.sh`, `index-coverage.sh` (be-hono) | Skema dan migrasi selaras; setiap foreign key punya indeks | di `gates.list` | Tanpa pergeseran, tanpa join lambat |
| `ci-env.sh`, `.env.ci.example` (be-hono) | Menjalankan tes unit persis dengan variabel CI (file env yang diteruskan pemanggil CI, bawaannya `.env.ci.example`) tanpa apa pun dari shell Anda atau file `.env` | di `gates.list`; satu file: `bash scripts/check/ci-env.sh bun test <path>` | Tes yang hanya lolos dengan kredensial lokal Anda gagal sebelum CI |
| `coverage-policy.mjs`, `.pre-commit-config.yaml` (ai-fastapi) | Batas cakupan; ruff, mypy, pytest, vulture, import-linter | `uv run pre-commit run` | Gate Python |
| `audit.ts`, `.github/scripts/check-comment-*` (docs-nextra, fe-nextjs) | Audit dependensi, gaya komentar | di `gates.list` | Advisory dan komentar berlebih tertangkap |
| `endpoints.ts`, `crypto-interop.ts`, `payload-vectors.json`, `generate/endpoints.ts` (fe-nextjs, be-hono, opsional) | Pemeriksa registri, drift, dan interop kontrak payload, serta generator registri | `bun run check:endpoints`, `bun run check:crypto-interop` | Yang tersegel tetap tersegel, dan salinan cipher tetap sepakat |
| `openapi.ts`, `generate/openapi.ts` (be-hono) | Spec terbangun, menjelaskan minimal satu rute, memuat kontrak `Problem` (enum kode inline, `x-problem-type-base`, tanpa `about:blank`), dan sama dengan `openapi.json` yang di-commit; `spec:export` menuliskannya | `bun run check:openapi`, `bun run spec:export` | Frontend membuat klien dari spec yang terkini dan mengenali setiap error dari type-nya |
| `dockerfile.ts` (fe-nextjs, be-hono) | Image membuat kliennya sebelum build, mem-pin digest berversi, menjalankan Bun yang dipakai gate | `bun run check:dockerfile` | Gate hijau berarti image yang berfungsi |
| `skeleton-pairs.ts` (fe-nextjs, opsional) | Skeleton yang di-render layar diukur di harness, atau dicatat beserta alasannya | `bun run check:skeleton-pairs` | Skeleton diukur, bukan ditebak |
| `3d-budget.mjs` (fe-threejs) | Anggaran model, segitiga, dan tekstur untuk glTF/GLB | `node scripts/check/3d-budget.mjs` | Aset 3D yang tetap termuat di ponsel |
| `verify-deploy.sh`, `trigger-deploy.sh` (deploy) | Smoke test dari luar; pemicu webhook yang menganggap 3xx sebagai kegagalan | lewat perintah deploy | Deploy dibuktikan, bukan diasumsikan |
| `scripts/check/terms.mjs` (core) | Kata yang diputuskan repo untuk tidak dipakai tentang dirinya | di `gates.list` | Nama yang sudah pensiun atau klaim tanpa dasar tidak ikut rilis |
| `ci-env.sh`, `coverage.sh`, `coverage-per-file.mjs`, `coverage-policy.mjs`, `coverage-exempt.txt` (be-go, be-axum, ios-swiftui) | Setiap tes hanya dengan variabel CI, lalu setiap file 100% dalam metrik yang dilaporkan toolchain-nya; gate yang dilemahkan ditolak | di `gates.list`: `bash scripts/check/ci-env.sh bash scripts/check/coverage.sh` | Tes yang hanya lolos di mesinmu gagal sebelum CI |
| `payload-registry.mjs`, `generate/payload-registry.mjs`, `payload-vectors.json` (be-go, be-axum, ios-swiftui) | Separuh statis kontrak payload untuk Go, Rust, dan Swift: registri yang dibangkitkan dari dokumen OpenAPI dan `payload.config.json`, lalu diperiksa | `node scripts/check/payload-registry.mjs` | Lolos sebagai belum diadopsi sampai `payload.config.json` ada, lalu memegang setiap route pada kebijakannya |
| `lint.sh`, `tools.env` (be-go) | golangci-lint atas seluruh modul dengan `.golangci.yml`, pada versi yang di-pin `tools.env` | `bash scripts/check/lint.sh` | Satu versi linter di setiap laptop dan di CI |
| `generated.sh` (be-go) | Membangkitkan ulang server, spec yang diekspor, dan kode query di salinan sementara lalu gagal pada perbedaan apa pun; menolak `SELECT *` | `bash scripts/check/generated.sh`, `--write` untuk membangkitkan ulang | Kode hasil generator selalu cocok dengan spec dan SQL-nya |
| `endpoints.sh` (be-go) | Tanpa literal path `/api/` di Go tulisan tangan | `bash scripts/check/endpoints.sh` | Setiap route berasal dari spec |
| `pooler.sh` (be-go, be-axum, opsional) | Pool milik layanan di balik PgBouncer dalam mode transaksi | Input `pgbouncer-tests` di quality gate; tidak ada di `gates.list` | Yang hanya rusak di balik pooler, seperti prepared statement dan pengaturan sesi, gagal di CI |
| `rustfmt.sh` (be-axum) | `cargo fmt --check` atas seluruh crate, hanya membaca | `bash scripts/check/rustfmt.sh` | Format sudah beres sebelum review |
| `cargo-policy.sh` (be-axum) | Warning ditolak, sqlx offline, toolchain yang di-pin, lockfile yang dilacak, `--locked` di setiap panggilan cargo, overflow check di release | `bash scripts/check/cargo-policy.sh` | Setiap panggilan cargo membangun crate yang sama dengan cara yang sama |
| `rust-source.mjs` (be-axum) | Yang tidak diperiksa compiler dan clippy: panjang file dan handler, satu rumah untuk route, batas lapisan | `node scripts/check/rust-source.mjs` | Aturan tata letak bertahan tanpa reviewer |
| `xcode-settings.sh`, `privacy-manifest.sh` (ios-swiftui) | Pengaturan build ada di `Config/*.xcconfig`; privacy manifest menyebut alasan untuk setiap required-reason API yang dipakai kode | `bash scripts/check/xcode-settings.sh`, `bash scripts/check/privacy-manifest.sh` | Pengaturan proyek dan privacy manifest tidak bisa bergeser tanpa ketahuan |
| `package-graph.sh`, `package-graph.json` (ios-swiftui) | Paket logika menjaga lapisan yang dijelaskan aturan, dan hanya plugin build-tool yang diizinkan | `bash scripts/check/package-graph.sh` | Logika tetap bisa diuji tanpa simulator |
| `i18n-catalog.mjs`, `i18n-catalog.json`, `error-codes.sh` (ios-swiftui) | Setiap key String Catalog punya setiap locale; kode error aplikasi selaras dengan spec backend | `node scripts/check/i18n-catalog.mjs`, `bash scripts/check/error-codes.sh` | Tidak ada layar yang menampilkan key, dan tidak ada kode error yang tak terpetakan |
| `lint-suppressions.sh` (ios-swiftui) | Setiap penonaktifan lint menyebut alasannya; yang tidak bisa dibuktikan usang ditolak | `bash scripts/check/lint-suppressions.sh` | Peringatan yang dibungkam tetap punya alasannya |
| `scripts/ios/api-client.sh`, `scripts/ios/app.sh` (ios-swiftui) | Membangkitkan ulang klien API dari salinan spec backend; membangun dan menguji aplikasi di simulator, tanpa pernah menandatangani | `bash scripts/ios/api-client.sh --check`, `bash scripts/ios/app.sh` | Drift klien terlihat lewat exit code, dan build tidak pernah butuh identitas penandatanganan |

</details>

### Workflow CI

Semua CI **hanya untuk pull request**: tanpa trigger `push:`, tanpa jadwal, tanpa Dependabot.
Setiap action di-pin ke SHA commit lengkap beserta komentar versi, izinnya baca-saja, dan checkout
tidak menyimpan token.

| Nama | Fungsinya | Cara memakai | Mengapa berguna |
| --- | --- | --- | --- |
| `<stack>-quality-gate.yml` (delapan reusable workflow di repo ini) | Pasang dari lockfile, jalankan `gates.list`, batas cakupan, `.env` yang ter-commit, pemindaian HTML tak aman/`eval`/skema URL pada baris yang ditambahkan, gitleaks, audit, SkillSpector, build, source map, tambahan per stack | Setup memasang pemanggilnya; lihat [CI](#ci-workflow-yang-dapat-dipakai-ulang) | Satu gate, banyak repo, satu pin |
| `deepseek-review.yml`, `deploy-webhook.yml`, `strip-ai.yml` (reusable, repo ini) | Review AI, deploy saat merge, dan pembersihan konfigurasi agen di balik pemanggil di bawah | Setup memasang pemanggilnya; lihat [CI](#ci-workflow-yang-dapat-dipakai-ulang) | Satu implementasi teruji, di-pin oleh setiap pemanggil |
| `.github/workflows/quality-gate.y*ml` (di repo Anda) | Pemanggil kecil untuk gate stack Anda, pada pull request | Dipasang oleh setup (lewat pertanyaan `ci-gate` bila ada) | Tidak perlu menyalin apa pun dengan tangan |
| `codeql.yml`, `dependency-review.yml`, `workflows-lint.yml` (core, di repo Anda) | CodeQL di PR; dependensi baru yang rentan atau berlisensi buruk; actionlint, zizmor, dan pinact saat workflow berubah | Dipasang oleh setup agent-core | Pemeriksaan rantai pasok tanpa penjadwal |
| `deepseek-review.yml` (setiap stack; opsional) | Review DeepSeek atas setiap pull request sebagai satu komentar, diperbarui lewat `/ask-deepseek`; membaca diff lewat API, tidak menjalankan kode pull request | `deepseek-review=yes`, lalu secret `DEEPSEEK_API_KEY` | Pembaca kedua dengan biaya satu atau dua sen per review |
| `deploy.yml` (deploy; opsional) | POST ke webhook deploy Anda saat pull request di-merge ke `prod`; 3xx atau 4xx menggagalkan job | `deploy-on-merge=yes`, lalu secret `DEPLOY_WEBHOOK_URL` | Deploy mengikuti merge; deploy yang ditolak menjadi merah |
| `strip-ai.yml` (deploy; opsional) | Setelah merge ke `prod`, menghapus konfigurasi agen di sana, merge balik ke `dev`, lalu memeriksa keduanya | `strip-ai=yes` | Produksi tidak membawa instruksi agen |
| `react-doctor.yml` (fe-nextjs, fe-nextjs-static, docs-nextra; opsional) | Komentar React Doctor yang bersifat saran di PR; action milik vendor melapor ke layanan skornya | Pertanyaan setup (disarankan **no**) | Tidak pernah menggagalkan pemeriksaan |
| `changelog.yaml`, `ci-cd.yaml` (docs-nextra; opsional) | Membuat ulang halaman dokumentasi dan deploy saat merge ke `prod` | Pertanyaan setup | Dokumentasi mengikuti kode |
| `actions/quality-gate` (repo ini) | Composite action yang dijalankan kedelapan gate reusable: rencana, instalasi, gate, batas cakupan, pemindaian diff, gitleaks | Dipanggil oleh reusable workflow; lihat [README-nya](actions/quality-gate/README.md) | Satu implementasi teruji di balik gate setiap stack |
| `actions/deepseek-review`, `actions/deploy-webhook`, `actions/strip-ai` (repo ini) | Langkah di balik review, deploy, dan pembersihan | Dipanggil oleh reusable workflow; lihat README-nya: [review](actions/deepseek-review/README.md), [deploy](actions/deploy-webhook/README.md), [strip](actions/strip-ai/README.md) | Diuji dengan bats terhadap tiruan HTTPS lokal |
| `self-test.yml` (repo ini) | validate `--strict`, katalog dan versi, ShellCheck, bats di macOS dan Ubuntu, lint workflow, gitleaks, pasangan README | Berjalan di setiap PR di sini | Kit menguji dirinya dengan cara yang sama |

### File konfigurasi

| File | Fungsinya | Cara memakai | Mengapa berguna |
| --- | --- | --- | --- |
| `.claude/agent-config-kit.lock` | Mencatat apa yang ditulis setup; membuat repo ikut serta | Commit; jangan diedit | Hook menyala di setiap clone; pergeseran bisa diukur |
| `.claude/agent-config.json` | Pengaturan hook per repo (opsional) | Salin key dari `.claude/agent-config.example.json` | Menyetel satu aturan tanpa mem-fork kit |
| `.claude/settings.json` | Izin, sandbox, plugin tim (digabung oleh setup) | Edit di luar entri milik kit | Sistem izin menjadi lapisan cadangan hook |
| Blok `CLAUDE.md` | `## Agent config kit`: alur dan aturan rumah, sekitar 25 baris | Dikelola setup dan sync | Panduan pendek yang selalu dimuat |
| Blok `.gitignore` | State hook, pengaturan lokal, file env asli, hasil build | Dikelola setup dan sync | Rahasia dan state tidak pernah ter-commit |
| `scripts/check/gates.list` | Gate mana yang berjalan, dan pada apa | Edit bebas (seeded) | Gate Anda, daftar Anda |
| `scripts/check/site.config.json` (static) | URL situs, mode, dan anggaran | Edit bebas (seeded) | Pemeriksaan yang pas untuk situs Anda |
| `scripts/check/3d-budget.json` (threejs) | Batas aset dan pengecualian | Edit bebas (seeded) | Anggaran beserta alasannya |
| `.mcp.json` (core, opsional) | Serena, GitHub, Context7, database baca-saja, masing-masing di-pin | Jawab `mcp=yes` saat setup | Server yang diharapkan oleh perintah |
| `.claude/mcp/*.example.json` (core) | Server yang jarang dipakai (platform deploy, penyedia VPS, Cloudflare), mati secara bawaan | `claude --mcp-config .claude/mcp/<nama>.json` untuk satu sesi | Tool-nya tidak memenuhi konteks setiap sesi |
| `.gitleaks.toml` (core) | Mempertahankan aturan bawaan gitleaks; hanya meloloskan token palsu milik probe hook dan referensi `${VARIABLE}` | Dibaca gate pre-commit dan CI | Pemindaian rahasia yang tetap ketat |
| `.skillspector-baseline.yaml` (core) | Temuan SkillSpector yang sudah di-review dan boleh diabaikan gate skill | Edit saat Anda memilah sebuah temuan | Setiap temuan yang diabaikan tercatat |
| `*.example.md`, `.claude/*.example.md` (core dan stack) | Catatan operasi, database, runner CI, analitik, Serena, produk, dan desain untuk diisi | Salin ke nama tanpa `.example` lalu isi | Perintah membaca fakta Anda, bukan menebak |
| `.claude/docs/lint-config.md` (fe-nextjs, static, be-hono) | Alasan setiap aturan dan override lint (konfigurasinya JSON biasa) | Baca sebelum mengubah sebuah aturan | Aturan tetap punya alasannya |
| `.github/PULL_REQUEST_TEMPLATE/*.md` (stack) | Template pull request untuk pekerjaan ke `dev` dan untuk promosi | Dipilih oleh `/agent-core:create-pr` | Setiap PR memuat yang dibutuhkan reviewer |
| `.github/CODEOWNERS` (stack) | Siapa yang diminta GitHub untuk me-review: penangkap semua, ditambah CI, guardrail, dan apa yang sampai ke produksi | Ganti `@your-github-handle` (seed) | Perubahan pada guard mendapat perhatian khusus |
| `.claude/OPERATIONS.example.md` | Target deploy dan perintah adapter | Salin ke `OPERATIONS.md` lalu isi | `promote` mengenal platform Anda |

### Setiap berkas yang dipasang

Dihasilkan dari template dan `_kit/setup.json` setiap plugin: setiap berkas yang bisa ditulis setup,
kapan ditulis, dan apa isinya (judul berkasnya, dalam bahasa Inggris). "Milik Anda" berarti setup
membuatnya sekali dan sync tidak pernah membandingkannya lagi.

<!-- files:start -->
<!-- Generated by scripts/catalog.mjs from the plugin manifests, docs/ and docs/catalog.json. Edit those, then run it. -->

<details>
<summary><strong>agent-core</strong>: 47 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/CI-RUNNERS.example.md` | jika `profile=full`; sync menjaganya tetap terbaru | CI Runners — Two Pools Behind Repository Variables |
| `.claude/DATABASE.example.md` | jika `profile=full`; sync menjaganya tetap terbaru | Postgres — MCP Access for Debugging |
| `.claude/OPERATIONS.example.md` | jika `profile=full`; sync menjaganya tetap terbaru | Operations — Hooks, GitHub and CI, Reviews, MCP, Deploys, Access |
| `.claude/agent-config.example.json` | jika `profile=lite` / `profile=full`; sync menjaganya tetap terbaru | Setiap pengaturan hook beserta default-nya; salin key yang Anda ubah ke agent-config.json |
| `.claude/mcp/cloudflare.example.json` | jika `profile=full`; sync menjaganya tetap terbaru | Server MCP Cloudflare sesuai kebutuhan, dimuat untuk satu sesi dengan --mcp-config |
| `.claude/mcp/deploy-platform.example.json` | jika `profile=full`; sync menjaganya tetap terbaru | Server MCP platform deploy sesuai kebutuhan, untuk diisi dan di-pin |
| `.claude/mcp/vps-provider.example.json` | jika `profile=full`; sync menjaganya tetap terbaru | Server MCP penyedia VPS sesuai kebutuhan, untuk diisi dan di-pin |
| `.claude/rules/common/folder-shape.md` | jika `profile=full`; sync menjaganya tetap terbaru | SHAPE — Folder Shape |
| `.claude/rules/common/working-agreements.md` | jika `profile=full`; sekali; lalu milik Anda | Working Agreements |
| `.claude/rules/go/dead-code.md` | jika `profile=full`, `language=go`; sync menjaganya tetap terbaru | Dead code (Go) |
| `.claude/rules/go/types.md` | jika `profile=full`, `language=go`; sync menjaganya tetap terbaru | Checked types (Go) |
| `.claude/rules/python/dead-code.md` | jika `profile=full`, `language=python` / `language=both`; sync menjaganya tetap terbaru | Dead code (Python) |
| `.claude/rules/python/types.md` | jika `profile=full`, `language=python` / `language=both`; sync menjaganya tetap terbaru | No `Any` (Python) |
| `.claude/rules/rust/dead-code.md` | jika `profile=full`, `language=rust`; sync menjaganya tetap terbaru | Dead code (Rust) |
| `.claude/rules/rust/types.md` | jika `profile=full`, `language=rust`; sync menjaganya tetap terbaru | No casts, no `unsafe` (Rust) |
| `.claude/rules/swift/dead-code.md` | jika `profile=full`, `language=swift`; sync menjaganya tetap terbaru | Dead code (Swift) |
| `.claude/rules/swift/types.md` | jika `profile=full`, `language=swift`; sync menjaganya tetap terbaru | No forced types (Swift) |
| `.claude/rules/typescript/dead-code.md` | jika `profile=full`, `language=typescript` / `language=both`; sync menjaganya tetap terbaru | Dead code (TypeScript) |
| `.claude/rules/typescript/types.md` | jika `profile=full`, `language=typescript` / `language=both`; sync menjaganya tetap terbaru | No `any` (TypeScript) |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.github/workflows/codeql.yml` | jika `profile=full`; sync menjaganya tetap terbaru | CodeQL: code scanning on pull requests, advanced setup. |
| `.github/workflows/dependency-review.yml` | jika `profile=full`; sync menjaganya tetap terbaru | Dependency Review: fails a pull request that adds or bumps a dependency with a known vulnerability of high or critical severity. |
| `.github/workflows/workflows-lint.yml` | jika `profile=full`; sync menjaganya tetap terbaru | Workflows Lint: static checks for GitHub Actions files. |
| `.gitleaks.toml` | jika `profile=full`; sekali; lalu milik Anda | Gitleaks configuration, installed once by /agent-core:setup and yours from then on. |
| `.mcp.json` | jika `profile=full`, `mcp=yes`; sekali; lalu milik Anda | Server MCP proyek, masing-masing di-pin: Serena, GitHub, Context7, database baca-saja |
| `.skillspector-baseline.yaml` | jika `profile=full`; sekali; lalu milik Anda | SkillSpector triage record for scripts/check/skills.sh. |
| `docs/unlock.md` | jika `profile=lite` / `profile=full`; sync menjaganya tetap terbaru | Unlocking secrets and database writes |
| `scripts/check/ai-config.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The AI-config checks that pre-commit and the CI quality gate share, so a docs-only commit meets them before CI does. |
| `scripts/check/double-assertion.sh` | jika `profile=full`, `language=typescript` / `language=both`; sync menjaganya tetap terbaru | Refuses a TypeScript double assertion through `unknown` (`x as unknown as T`), which switches off the compiler's overlap check. |
| `scripts/check/folder-shape.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | SHAPE — folder shape. |
| `scripts/check/gates.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Runs this repo's gates from scripts/check/gates.list: one log per gate, a table at the end, and the tail of every failure. |
| `scripts/check/hook-probes.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Proves the Claude Code hooks block what they must and let through what they must: every probe is fed to its hook the way Claude Code does it, JSON on stdin, and judged by exit code and output. |
| `scripts/check/hook-probes.tsv` | jika `profile=full`; sync menjaganya tetap terbaru | Probes for .claude/hooks/safety-check.sh, run by scripts/check/hook-probes.sh. |
| `scripts/check/secrets.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Scans the staged changes for secrets before they become a commit: `gitleaks git --staged` (what `gitleaks protect --staged` was) with this repo's .gitleaks.toml. |
| `scripts/check/skills.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Scans skills, slash commands, subagents and hooks with NVIDIA SkillSpector, pinned to one commit. |
| `scripts/check/terms.config.json` | jika `profile=full`; sekali; lalu milik Anda | Kata yang ditolak repo ini beserta alasannya, dan frasa persis yang diizinkan |
| `scripts/check/terms.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Terms guard: the words a project has decided not to use about itself. |
| `scripts/env/envfile.py` | jika `profile=lite` / `profile=full`; sync menjaganya tetap terbaru | Membaca dan menulis satu key .env untuk show.sh dan set.sh, nilainya tersamar |
| `scripts/env/set.sh` | jika `profile=lite` / `profile=full`; sync menjaganya tetap terbaru | Sets one key of a .env file to the value on stdin, while the user has unlocked env (scripts/ops/unlock.sh env). |
| `scripts/env/show.sh` | jika `profile=lite` / `profile=full`; sync menjaganya tetap terbaru | Lists the keys of a .env file with every secret value masked, then the keys that differ from its template (.env.&lt;target&gt;.example). |
| `scripts/ops/pr-ready.sh` | jika `profile=lite` / `profile=full`; sync menjaganya tetap terbaru | Says whether a pull request can be merged, in one read: its checks, GitHub's mergeability, the review threads nobody resolved, and whether its head is the branch its base expects. |
| `scripts/ops/unlock.sh` | jika `profile=lite` / `profile=full`; sync menjaganya tetap terbaru | Opens one of the locks the hooks keep shut, for a few minutes, or shows or closes them |
| `scripts/sync/workflows.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Mirrors _workflow-source/ into .agent/workflows/ and .claude/commands/. |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (3 baris) | `.claude/state/`, `.claude/settings.local.json`, `.claude/session-logs/` |
| `package.json` | hanya script yang belum ada: unlock | `scripts` |
| `.claude/agent-config-kit.lock` | ditulis terakhir; keberadaannya menyalakan hook | Catatan apa yang ditulis setup; commit berkas ini |

</details>

<details>
<summary><strong>agent-ai-fastapi</strong>: 60 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/ANALYTICS.example.md` | jika `profile=full`, `analytics=yes`; sekali; lalu milik Anda | Analytics — Read API Access |
| `.claude/PAYLOAD-CONTRACT.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract: Sealed Bodies and One Endpoint Registry |
| `.claude/SERENA-WORKSPACE.example.md` | jika `profile=full`, `serena-workspace=yes`; sekali; lalu milik Anda | Serena — Multi-Repo Workspace Scoping |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/a-check-that-matches-nothing-passes.md` | jika `profile=full`; sync menjaganya tetap terbaru | A check whose scanner matches nothing reports success |
| `.claude/anti-patterns/git-apply-check-passes-then-deletes.md` | jika `profile=full`; sync menjaganya tetap terbaru | `git apply --check` passes, then the patch deletes the files |
| `.claude/anti-patterns/hooks-read-env-vars-never-set.md` | jika `profile=full`; sync menjaganya tetap terbaru | A hook that reads `CLAUDE_TOOL_INPUT_*` never fires |
| `.claude/anti-patterns/hooks-silent-noop-on-macos.md` | jika `profile=full`; sync menjaganya tetap terbaru | Hooks that silently do nothing on macOS |
| `.claude/anti-patterns/pythonpath-breaks-mypy-plugin.md` | jika `profile=full`; sync menjaganya tetap terbaru | Inherited `PYTHONPATH` breaks mypy's pydantic plugin |
| `.claude/anti-patterns/shared-git-index-across-sessions.md` | jika `profile=full`; sync menjaganya tetap terbaru | One checkout, several sessions, one `.git/index` |
| `.claude/docs/code-review-checklist.md` | jika `profile=full`; sekali; lalu milik Anda | Code Review Checklist |
| `.claude/examples/pipeline/README.md` | jika `profile=full`, `pipeline=yes`; sekali; lalu milik Anda | Pipeline shape — a service that owns its schema |
| `.claude/examples/pipeline/alembic.md` | jika `profile=full`, `pipeline=yes`; sekali; lalu milik Anda | Alembic and the Schema |
| `.claude/examples/pipeline/pipeline-testing.md` | jika `profile=full`, `pipeline=yes`; sekali; lalu milik Anda | Testing the Pipeline |
| `.claude/examples/pipeline/pipeline.md` | jika `profile=full`, `pipeline=yes`; sekali; lalu milik Anda | Pipeline Patterns |
| `.claude/rules/backend/fastapi.md` | jika `profile=full`; sync menjaganya tetap terbaru | FastAPI Patterns |
| `.claude/rules/backend/performance.md` | jika `profile=full`; sync menjaganya tetap terbaru | Performance |
| `.claude/rules/backend/providers.md` | jika `profile=full`; sync menjaganya tetap terbaru | Providers — the wrapping-API layer |
| `.claude/rules/backend/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Testing Conventions |
| `.claude/rules/common/coding-style.md` | jika `profile=full`; sync menjaganya tetap terbaru | Coding Style |
| `.claude/rules/common/patterns.md` | jika `profile=full`; sync menjaganya tetap terbaru | Common Patterns |
| `.claude/rules/common/payload-contract.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract (short form) |
| `.claude/rules/common/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Testing Requirements |
| `.claude/rules/python/coverage.md` | jika `profile=full`; sync menjaganya tetap terbaru | COVER — Test Coverage (Python) |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.dockerignore` | jika `profile=full`; sekali; lalu milik Anda | The Docker build context. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/PULL_REQUEST_TEMPLATE/dev.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk pekerjaan yang masuk ke dev |
| `.github/PULL_REQUEST_TEMPLATE/promotion.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk promosi dev ke prod |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-ai-fastapi:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yml` | jika `profile=full`, `ci-gate=yes`; sync menjaganya tetap terbaru | Quality Gate for a FastAPI + LLM service: every pull request into a protected branch runs the FastAPI gate that agent-config-kit ships as a reusable workflow (ai-fastapi-quality-gate.yml; its header lists the checks). |
| `.pre-commit-config.yaml` | jika `profile=full`; sekali; lalu milik Anda | The commit gate. |
| `AGENTS.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | AGENTS.md — &lt;repo-name&gt; |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | &lt;Project Name&gt; — Claude Code Config |
| `SSOT.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | SSOT.md — &lt;repo-name&gt; |
| `payload.config.json` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Sakelar kontrak payload (strict, di-commit), pengecualian rute beserta alasannya, dan repo peer yang ikut diperiksa |
| `pyproject.toml` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | Pengaturan proyek Python dan tool-nya: ruff, mypy, pytest, coverage, vulture |
| `scripts/check/coverage-policy.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: refuses a coverage gate that was weakened. |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates. |
| `scripts/check/payload-vectors.json` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Vektor uji bersama yang wajib dibuka dan ditolak setiap implementasi envelope, termasuk kesepakatan kuncinya; tidak pernah dibuat ulang agar lolos |
| `scripts/vulture/whitelist.py` | jika `profile=full`; sekali; lalu milik Anda | Nama yang tidak boleh dilaporkan vulture sebagai dead code |
| `src/app/core/payload/__init__.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract package. |
| `src/app/core/payload/codec.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Sealing and opening JSON envelopes with AES-256-GCM. |
| `src/app/core/payload/envelope.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The envelope format, freshness and AAD builders. |
| `src/app/core/payload/errors.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload error codes. |
| `src/app/core/payload/keys.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Pre-shared key rings for server-to-server hops. |
| `src/app/core/payload/middleware.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract as plain ASGI middleware. |
| `src/app/core/payload/mode.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The strict/off switch of the payload contract. |
| `src/app/core/payload/policy.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The route registry types and the policy decisions. |
| `tests/unit/core/payload/__init__.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the payload contract; a package so their module names never collide. |
| `tests/unit/core/payload/test_codec.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for app.core.payload.codec: part of the payload contract. |
| `tests/unit/core/payload/test_envelope.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for app.core.payload.envelope: part of the payload contract. |
| `tests/unit/core/payload/test_keys.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for app.core.payload.keys: part of the payload contract. |
| `tests/unit/core/payload/test_middleware.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for app.core.payload.middleware: part of the payload contract. |
| `tests/unit/core/payload/test_mode.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for app.core.payload.mode: part of the payload contract. |
| `tests/unit/core/payload/test_policy.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for app.core.payload.policy: part of the payload contract. |
| `tests/unit/core/payload/test_vectors.py` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for app.core.payload.vectors: part of the payload contract. |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (18 baris) | `.serena/`, `.skillspector/`, `.env`, `.env.*`, `!.env.example`, `!.env.*.example`, `.venv/`, `__pycache__/`, `*.pyc`, `.pytest_cache/`, `.mypy_cache/`, `.ruff_cache/`, `.import_linter_cache/`, `.coverage`, `htmlcov/`, `dist/`, `build/`, `*.egg-info/` |
| `pyproject.toml` | manual: draft menyebut `_kit/snippets/pyproject.tools.toml` | |

</details>

<details>
<summary><strong>agent-be-axum</strong>: 124 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.cargo/config.toml` | jika `profile=full`; sekali; lalu milik Anda | Cargo reads this on every call in the repo, so the hook, the gates, CI and every laptop agree. |
| `.claude/ANALYTICS.example.md` | jika `profile=full`, `analytics=yes`; sync menjaganya tetap terbaru | Analytics — Read API Access |
| `.claude/PAYLOAD-CONTRACT.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract: Sealed Bodies and One Endpoint Registry |
| `.claude/SERENA-WORKSPACE.example.md` | jika `profile=full`, `serena-workspace=yes`; sync menjaganya tetap terbaru | Serena — Multi-Repo Workspace Scoping |
| `.claude/agent-config.json` | jika `profile=lite` / `profile=full`, `migrations=yes`; sekali; lalu milik Anda | Pengaturan hook untuk stack ini, seperti generatedPaths atau migrationsDirs |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/axum-json-rejection-echoes-input.md` | jika `profile=full`; sync menjaganya tetap terbaru | axum's `Json` rejection quotes the value the client sent |
| `.claude/anti-patterns/cached-plan-after-schema-change.md` | jika `profile=full`; sync menjaganya tetap terbaru | `cached plan must not change result type` after a migration |
| `.claude/anti-patterns/cic-inside-transaction.md` | jika `profile=full`; sync menjaganya tetap terbaru | `CREATE INDEX CONCURRENTLY` inside a transaction |
| `.claude/anti-patterns/cic-retry-keeps-invalid-index.md` | jika `profile=full`; sync menjaganya tetap terbaru | A retried `CREATE INDEX CONCURRENTLY IF NOT EXISTS` keeps an INVALID index |
| `.claude/anti-patterns/ddl-without-lock-timeout.md` | jika `profile=full`; sync menjaganya tetap terbaru | DDL without `lock_timeout` stalls every query on the table |
| `.claude/anti-patterns/default-privileges-without-for-role.md` | jika `profile=full`; sync menjaganya tetap terbaru | `ALTER DEFAULT PRIVILEGES` without `FOR ROLE` |
| `.claude/anti-patterns/enum-value-used-in-same-transaction.md` | jika `profile=full`; sync menjaganya tetap terbaru | A new enum value used in the transaction that added it |
| `.claude/anti-patterns/inner-allow-escapes-allow-attributes.md` | jika `profile=full`; sync menjaganya tetap terbaru | `#![allow(...)]` passes clippy's `allow_attributes` and never goes stale |
| `.claude/anti-patterns/panic-abort-kills-catchpanic.md` | jika `profile=full`; sync menjaganya tetap terbaru | `panic = "abort"` turns CatchPanicLayer off in production, and no test notices |
| `.claude/anti-patterns/pgbouncer-rejects-startup-parameters.md` | jika `profile=full`; sync menjaganya tetap terbaru | PgBouncer refuses timeouts sent as startup parameters |
| `.claude/anti-patterns/read-only-default-is-not-a-boundary.md` | jika `profile=full`; sync menjaganya tetap terbaru | A read-only default is not a read-only role |
| `.claude/anti-patterns/request-id-trusts-client.md` | jika `profile=full`; sync menjaganya tetap terbaru | `SetRequestIdLayer` keeps whatever `x-request-id` the client sent |
| `.claude/anti-patterns/serde-accepts-unknown-fields.md` | jika `profile=full`; sync menjaganya tetap terbaru | serde accepts fields the type does not have |
| `.claude/anti-patterns/session-state-behind-transaction-pooler.md` | jika `profile=full`; sync menjaganya tetap terbaru | Session state behind a transaction pooler |
| `.claude/anti-patterns/sqlx-applies-older-migration-silently.md` | jika `profile=full`; sync menjaganya tetap terbaru | sqlx applies a migration older than the newest applied one, out of order |
| `.claude/anti-patterns/sqlx-macros-read-ancestor-env.md` | jika `profile=full`; sync menjaganya tetap terbaru | sqlx's macros read `.env` files from every parent folder at compile time |
| `.claude/anti-patterns/sqlx-persistent-false-behind-pooler.md` | jika `profile=full`; sync menjaganya tetap terbaru | `.persistent(false)` behind a transaction pooler returns another client's rows |
| `.claude/anti-patterns/timeoutlayer-new-answers-408.md` | jika `profile=full`; sync menjaganya tetap terbaru | `TimeoutLayer::new` answers 408, and it is deprecated |
| `.claude/anti-patterns/unindexed-foreign-keys.md` | jika `profile=full`; sync menjaganya tetap terbaru | Foreign keys without an index |
| `.claude/anti-patterns/utoipa-route-bypasses-spec.md` | jika `profile=full`; sync menjaganya tetap terbaru | A route added with `.route()` is served but missing from `openapi.json` |
| `.claude/rules/backend/payload.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload contract in Rust (Rules 30 to 34) |
| `.claude/rules/backend/postgres.md` | jika `profile=full`; sync menjaganya tetap terbaru | PostgreSQL |
| `.claude/rules/backend/rust-service.md` | jika `profile=full`; sync menjaganya tetap terbaru | Rust + Axum service |
| `.claude/rules/backend/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Testing (Rule 25, Rule 26) |
| `.claude/rules/common/error-codes.md` | jika `profile=full`; sync menjaganya tetap terbaru | Error codes (Rules 6 to 9) |
| `.claude/rules/common/payload-contract.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract (short form) |
| `.claude/rules/rust/coverage.md` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: coverage in Rust (Rule 25) |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.config/nextest.toml` | jika `profile=full`; sekali; lalu milik Anda | cargo-nextest runs each test in its own process. |
| `.env.ci.example` | jika `profile=full`; sekali; lalu milik Anda | The variables the tests get in CI, and locally through scripts/check/ci-env.sh: dummy values only, never a real secret. |
| `.githooks/pre-commit` | jika `profile=full`; sekali; lalu milik Anda | The commit gate: the gates for what is staged, from the list CI runs. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/PULL_REQUEST_TEMPLATE/dev.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk pekerjaan yang masuk ke dev |
| `.github/PULL_REQUEST_TEMPLATE/promotion.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk promosi dev ke prod |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-be-axum:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yml` | jika `profile=full`, `ci-gate=yes`; sync menjaganya tetap terbaru | The gate's steps live in agent-config-kit's reusable workflow, pinned to one commit. |
| `.squawk.toml` | jika `profile=full`, `migrations=yes`; sekali; lalu milik Anda | squawk, the migration linter the quality gate runs over migrations/ (an exact release: new releases turn rules on). |
| `AGENTS.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | AGENTS.md — &lt;repo-name&gt; |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | &lt;Project Name&gt; |
| `Cargo.toml` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | A new Rust + Axum service, from agent-be-axum's starter. |
| `build.rs` | jika `profile=full`; sekali; lalu milik Anda | Rebuilds the crate when migrations/ changes. |
| `clippy.toml` | jika `profile=full`; sekali; lalu milik Anda | Clippy's settings for this repo. |
| `db/roles.sql` | jika `profile=full`, `migrations=yes`; sekali; lalu milik Anda | Role database: migrator, layanan (hanya DML, beserta timeout-nya), dan role agen yang hanya membaca |
| `deny.toml` | jika `profile=full`; sekali; lalu milik Anda | cargo-deny: advisories, bans, licenses and sources over the crates the build really uses. |
| `openapi.json` | jika `profile=full`; sekali; lalu milik Anda | Dokumen OpenAPI yang ditulis cargo run --bin openapi dari handler; hasil generator, tidak pernah diedit |
| `payload.config.json` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Sakelar kontrak payload (strict, di-commit), pengecualian rute beserta alasannya, dan repo peer yang ikut diperiksa |
| `rust-toolchain.toml` | jika `profile=full`; sekali; lalu milik Anda | The toolchain every cargo call in this repo uses: an exact release, the same on every laptop and in CI. |
| `rustfmt.toml` | jika `profile=full`; sekali; lalu milik Anda | rustfmt, stable options only: stable rustfmt ignores an unstable key with a warning and exit 0, so scripts/check/rustfmt.sh fails on that warning. |
| `scripts/check/cargo-policy.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The settings every cargo call in this repo depends on, held in place (Rules 27 to 29): - .cargo/config.toml sets [build] warnings = "deny" and [env] SQLX_OFFLINE = "true", and holds no [source], [registries], [registry] or [net] table and no runner: those would swap where crates come from or what runs the binaries, for every cargo call at once; - clippy.toml is at the root (without it clippy reads one from a parent folder); - rust-toolchain.toml pins an exact release, and Cargo.toml's rust-version, when set, names it; - Cargo.lock is tracked, and every cargo build, check, clippy, test, nextest, llvm-cov, run, doc, bench or install in gates.list, .githooks/, .github/workflows/ and a Dockerfile passes --locked (or --frozen); - [profile.release] sets overflow-checks = true, and no profile sets panic = "abort", which would end the process where CatchPanicLayer answers 500, while every test still passes. |
| `scripts/check/ci-env.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Runs a command with the environment CI's unit tests get, and nothing else: PATH, HOME, TMPDIR, the locale, CI=true and CI's test variables. |
| `scripts/check/coverage-exempt.txt` | jika `profile=full`; sekali; lalu milik Anda | Files left out of the coverage report: `&lt;glob&gt; # &lt;reason&gt;`, one per line, from the categories .claude/rules/rust/coverage.md lists. |
| `scripts/check/coverage-per-file.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Coverage per file: every measured file at 100%, in the metrics its toolchain reports. |
| `scripts/check/coverage-policy.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: refuses a coverage gate that was weakened. |
| `scripts/check/coverage.sh` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: every test, with coverage, then each file at 100% of its lines and functions (.claude/rules/rust/coverage.md). |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates: `bash scripts/check/gates.sh` runs them, and so does .githooks/pre-commit. |
| `scripts/check/migrations.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The sqlx migrations in migrations/ (Rules 11 and 12). |
| `scripts/check/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | The static half of the payload contract for the Go, Rust and Swift stacks (.claude/PAYLOAD-CONTRACT.md). |
| `scripts/check/payload-vectors.json` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Vektor uji bersama yang wajib dibuka dan ditolak setiap implementasi envelope, termasuk kesepakatan kuncinya; tidak pernah dibuat ulang agar lolos |
| `scripts/check/pooler.sh` | jika `profile=full`; sekali; lalu milik Anda | The pooler tier: tests/pooler runs the service's own pool through PgBouncer in transaction mode, where prepared statements, startup parameters and session settings break without an error. |
| `scripts/check/rust-source.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Rust source checks that the compiler and clippy do not make, over every tracked or new *.rs file (target/ and .sqlx/ aside, and a file that says @generated in its first five lines) |
| `scripts/check/rustfmt.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The format gate: `cargo fmt --check` over the whole crate, read-only. |
| `scripts/generate/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Writes the payload registry from the OpenAPI document and payload.config.json. |
| `scripts/generate/payload-server-key.mjs` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Writes a new P-256 key pair for the payload contract's key agreement, in the form PAYLOAD_SERVER_JWK holds it: base64url of the UTF-8 JSON {kty, crv, d, x, y}. |
| `scripts/lib/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | The payload registry's shared half for the Go, Rust and Swift stacks. |
| `src/bin/openapi.rs` | jika `profile=full`; sekali; lalu milik Anda | Writes the `OpenAPI` document to openapi.json at the crate root: `cargo run --locked --quiet --bin openapi`. |
| `src/lib.rs` | jika `profile=full`; sekali; lalu milik Anda | The service as a library: `main.rs`, `bin/openapi.rs` and the tests build it through [`app`] and [`openapi`]. |
| `src/main.rs` | jika `profile=full`; sekali; lalu milik Anda | Starts the service: configuration, the startup checks, the pool, and a server that drains in bounded time on SIGTERM or Ctrl-C. |
| `src/payload/boundary.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The boundary: everything the HTTP glue (`src/routes/payload.rs`) asks of the contract, with no HTTP type in it. |
| `src/payload/boundary_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test boundary payload: penolakan saat start, sisi yang disegel tiap rute, kunci pertukaran, membuka dan menyegel |
| `src/payload/cipher.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The one cipher on the wire: AES-256-GCM with a 96-bit nonce and the 128-bit tag appended. |
| `src/payload/cipher_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test AES-256-GCM: nonce baru tiap segel, satu penolakan untuk setiap kegagalan, kunci yang tidak pernah tercetak |
| `src/payload/code.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The closed set of ways an envelope can fail to become a payload (Rule 34). |
| `src/payload/code_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test kode ENVELOPE_*: nama di wire, judul, dan problem type dari tabel kontrak |
| `src/payload/codec.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | A JSON body into an envelope and back: the one place that decides the order of operations. |
| `src/payload/codec_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test menyegel dan membuka JSON: kesegaran dicek dulu, field base64url, plaintext yang bukan JSON |
| `src/payload/ecdh.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Key agreement for public clients (a browser, an app), which can hold no secret: a bundle is readable. |
| `src/payload/ecdh_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests of the server key and the key agreement. |
| `src/payload/encoding.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Bytes on the wire: every binary field of an envelope (nonce, ciphertext, a public key) travels inside JSON or a header as unpadded base64url, the characters a URL, a header parser or a log pipeline leaves alone. |
| `src/payload/encoding_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test base64url: tanpa padding di wire, base64 standar tetap terbaca |
| `src/payload/endpoints_generated.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | @generated by scripts/generate/payload-registry.mjs. |
| `src/payload/envelope.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The wire format: what an envelope is, and what its ciphertext is bound to. |
| `src/payload/envelope_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test envelope: hanya versi 1, jendela dua menit, string AAD |
| `src/payload/keyring.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Pre-shared keys for server callers, which never reach a client a person runs. |
| `src/payload/keyring_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test key ring: kid:base64key, rotasi dengan _NEXT, penolakan menyebut nama variabelnya |
| `src/payload/mod.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract's core (`.claude/PAYLOAD-CONTRACT.md`, Rules 30 to 34): envelopes, the cipher, key agreement, the key ring, the switch and the endpoint registry. |
| `src/payload/mode.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The switch: whether this service enforces the contract (Rule 33). |
| `src/payload/mode_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test sakelar strict/off: variabel menang, salah ketik ditolak, off tidak pernah di produksi |
| `src/payload/policy.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The registry's types, and the one place that decides what a policy seals (Rule 30). |
| `src/payload/policy_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test kebijakan dan pencarian registry, termasuk registry hasil generator |
| `src/payload/setup.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | What the boundary is built from at startup, and why it refuses to start. |
| `src/payload/setup_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit test error saat start: masing-masing menyebut apa yang harus diperbaiki, tidak pernah nilainya |
| `src/payload/vectors_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The shared known answers, `scripts/check/payload-vectors.json`, identical in every repo that speaks the format: this copy's AAD, cipher and key agreement against them (Rule 34). |
| `src/platform/config.rs` | jika `profile=full`; sekali; lalu milik Anda | The one reader of the process environment (Rule 19). |
| `src/platform/config_tests.rs` | jika `profile=full`; sekali; lalu milik Anda | Unit test pembaca konfigurasi |
| `src/platform/db.rs` | jika `profile=full`; sekali; lalu milik Anda | The connection pool: every limit set on purpose, none left at its default (Rule 17). |
| `src/platform/error.rs` | jika `profile=full`; sekali; lalu milik Anda | The error contract (Rule 6, Rule 7). |
| `src/platform/error_tests.rs` | jika `profile=full`; sekali; lalu milik Anda | Unit test kode error, body problem, dan base problem type |
| `src/platform/extract.rs` | jika `profile=full`; sekali; lalu milik Anda | `ValidJson&lt;T&gt;`: the one way a handler reads a JSON body (Rule 7). |
| `src/platform/extract_tests.rs` | jika `profile=full`; sekali; lalu milik Anda | Unit test ValidJson: 422 per field tanpa nilainya, 413 di atas batas |
| `src/platform/middleware.rs` | jika `profile=full`; sekali; lalu milik Anda | The layers every request passes, outermost first (Rule 18). |
| `src/platform/middleware_tests.rs` | jika `profile=full`; sekali; lalu milik Anda | Unit test layer: setiap status error polos menjadi problem dengan kode |
| `src/platform/mod.rs` | jika `profile=full`; sekali; lalu milik Anda | What every domain stands on: configuration, the pool, the error contract, the JSON extractor and the layers. |
| `src/platform/state.rs` | jika `profile=full`; sekali; lalu milik Anda | What every handler can reach: handles, never request data. |
| `src/routes/health.rs` | jika `profile=full`; sekali; lalu milik Anda | Liveness and readiness. |
| `src/routes/mod.rs` | jika `profile=full`; sekali; lalu milik Anda | Every route the service serves. |
| `src/routes/paths.rs` | jika `profile=full`; sekali; lalu milik Anda | The route registry (Rule 10): every path the service serves is spelled once, here, and named by its handler's `#[utoipa::path(path = paths::...)]`. |
| `src/routes/payload.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract at this service's edge (Rules 30 to 34; the wiring steps are in `src/payload/mod.rs`): the handshake a public client agrees its key through, the `ENVELOPE_*` codes in the document, the settings check `main.rs` runs, and [`seal`], which puts the layer (`payload_layer.rs`) in front of every merged route. |
| `src/routes/payload_client_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | What the layer tests share: a router of their own behind the layer, and a client written straight against the crates (the way another implementation would), so a test passes only when the two really interoperate. |
| `src/routes/payload_layer.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload layer, a `route_layer` over every merged route (Rules 30 and 31). |
| `src/routes/payload_layer_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The layer through a router of its own and the client in `payload_client_tests.rs`. |
| `src/routes/payload_tests.rs` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The contract wired into the real service: the handshake, the codes in the document, and settings that do not hold. |
| `tests/api/main.rs` | jika `profile=full`; sekali; lalu milik Anda | Handler tier: the real router and layers through `oneshot`, the way a client meets them, with a pool that never connects (Rule 26). |
| `tests/api/openapi.rs` | jika `profile=full`; sekali; lalu milik Anda | The contract: the committed openapi.json is what the code declares (Rule 10), and every operation declares its errors the way clients read them (Rule 8). |
| `tests/db/main.rs` | jika `profile=full`; sekali; lalu milik Anda | Database tier: each `#[sqlx::test]` gets its own database on the server `DATABASE_URL` names, with migrations/ applied, and reaches it through the same router a client does (Rule 26). |
| `tests/pooler/main.rs` | jika `profile=full`; sekali; lalu milik Anda | Pooler tier: the service's own pool through `PgBouncer` in transaction mode. |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (11 baris) | `.env`, `.env.*`, `!.env.example`, `!.env.*.example`, `.envrc`, `.serena/`, `.skillspector/`, `/coverage`, `/target`, `junit.xml`, `._*` |
| `Cargo.toml` | manual: draft menyebut `_kit/snippets/cargo.toml` | |

</details>

<details>
<summary><strong>agent-be-go</strong>: 133 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/ANALYTICS.example.md` | jika `profile=full`, `analytics=yes`; sync menjaganya tetap terbaru | Analytics — Read API Access |
| `.claude/PAYLOAD-CONTRACT.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract: Sealed Bodies and One Endpoint Registry |
| `.claude/SERENA-WORKSPACE.example.md` | jika `profile=full`, `serena-workspace=yes`; sync menjaganya tetap terbaru | Serena — Multi-Repo Workspace Scoping |
| `.claude/agent-config.json` | jika `profile=lite` / `profile=full`; sekali; lalu milik Anda | Pengaturan hook untuk stack ini, seperti generatedPaths atau migrationsDirs |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/cached-plan-after-schema-change.md` | jika `profile=full`; sync menjaganya tetap terbaru | `cached plan must not change result type` after a migration |
| `.claude/anti-patterns/cic-inside-transaction.md` | jika `profile=full`; sync menjaganya tetap terbaru | `CREATE INDEX CONCURRENTLY` inside a transaction |
| `.claude/anti-patterns/cic-retry-keeps-invalid-index.md` | jika `profile=full`; sync menjaganya tetap terbaru | A retried `CREATE INDEX CONCURRENTLY IF NOT EXISTS` keeps an INVALID index |
| `.claude/anti-patterns/closed-error-codes-are-not-closed.md` | jika `profile=full`; sync menjaganya tetap terbaru | A "closed" set of error codes that is not closed |
| `.claude/anti-patterns/ddl-without-lock-timeout.md` | jika `profile=full`; sync menjaganya tetap terbaru | DDL without `lock_timeout` stalls every query on the table |
| `.claude/anti-patterns/default-privileges-without-for-role.md` | jika `profile=full`; sync menjaganya tetap terbaru | `ALTER DEFAULT PRIVILEGES` without `FOR ROLE` |
| `.claude/anti-patterns/enum-value-used-in-same-transaction.md` | jika `profile=full`; sync menjaganya tetap terbaru | A new enum value used in the transaction that added it |
| `.claude/anti-patterns/golangci-lint-file-mode-and-fast-only.md` | jika `profile=full`; sync menjaganya tetap terbaru | golangci-lint on one file, or with `--fast-only`, checks the wrong thing |
| `.claude/anti-patterns/goose-never-detects-edited-migrations.md` | jika `profile=full`; sync menjaganya tetap terbaru | goose never notices an edited migration |
| `.claude/anti-patterns/json-decoder-accepts-unknown-and-case-insensitive-keys.md` | jika `profile=full`; sync menjaganya tetap terbaru | `encoding/json` accepts unknown keys and matches names without case |
| `.claude/anti-patterns/pgbouncer-rejects-startup-parameters.md` | jika `profile=full`; sync menjaganya tetap terbaru | PgBouncer refuses timeouts sent as startup parameters |
| `.claude/anti-patterns/pgx-describe-exec-behind-pooler.md` | jika `profile=full`; sync menjaganya tetap terbaru | pgx `describe_exec` (or a cache with no pooler support) behind PgBouncer |
| `.claude/anti-patterns/pgxpool-size-follows-cpu-count.md` | jika `profile=full`; sync menjaganya tetap terbaru | pgxpool's size follows the machine's CPU count |
| `.claude/anti-patterns/read-only-default-is-not-a-boundary.md` | jika `profile=full`; sync menjaganya tetap terbaru | A read-only default is not a read-only role |
| `.claude/anti-patterns/servemux-404-405-skip-problem-json.md` | jika `profile=full`; sync menjaganya tetap terbaru | ServeMux answers 404 and 405 in plain text |
| `.claude/anti-patterns/session-state-behind-transaction-pooler.md` | jika `profile=full`; sync menjaganya tetap terbaru | Session state behind a transaction pooler |
| `.claude/anti-patterns/unindexed-foreign-keys.md` | jika `profile=full`; sync menjaganya tetap terbaru | Foreign keys without an index |
| `.claude/rules/backend/go-payload.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload contract (Go) |
| `.claude/rules/backend/go-service.md` | jika `profile=full`; sync menjaganya tetap terbaru | Go service |
| `.claude/rules/backend/postgres.md` | jika `profile=full`; sync menjaganya tetap terbaru | PostgreSQL |
| `.claude/rules/backend/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Testing (Go) |
| `.claude/rules/common/error-codes.md` | jika `profile=full`; sync menjaganya tetap terbaru | Error codes (Go API) |
| `.claude/rules/common/payload-contract.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract (short form) |
| `.claude/rules/go/coverage.md` | jika `profile=full`; sync menjaganya tetap terbaru | COVER — Test Coverage (Go) |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.env.ci.example` | jika `profile=full`; sekali; lalu milik Anda | The variables the tests get in CI, and locally through scripts/check/ci-env.sh: dummy values only, never a real secret. |
| `.githooks/pre-commit` | jika `profile=full`; sekali; lalu milik Anda | The commit gate: the gates scripts/check/gates.list names for what is staged. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/PULL_REQUEST_TEMPLATE/dev.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk pekerjaan yang masuk ke dev |
| `.github/PULL_REQUEST_TEMPLATE/promotion.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk promosi dev ke prod |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-be-go:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yml` | jika `profile=full`, `ci-gate=yes`; sync menjaganya tetap terbaru | The gate's steps live in agent-config-kit's reusable workflow, pinned to one commit: this repo's scripts/check/gates.list again, the coverage floor, a PostgreSQL 18 database migrated from scratch (roles, foreign-key indexes, invalid indexes, timeouts), the migrations against the base branch, squawk, govulncheck, secrets and the build. |
| `.golangci.yml` | jika `profile=full`; sekali; lalu milik Anda | golangci-lint v2 (the version is pinned in scripts/check/tools.env): the linters and formatters scripts/check/lint.sh and the quality gate run. |
| `.squawk.toml` | jika `profile=full`, `migrations=yes`; sekali; lalu milik Anda | squawk, the migration linter (version pinned in scripts/check/tools.env). |
| `AGENTS.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | AGENTS.md: &lt;Project Name&gt; |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | &lt;Project Name&gt; |
| `api/oapi-codegen.yaml` | jika `profile=full`; sekali; lalu milik Anda | oapi-codegen's settings for the server in internal/httpapi. |
| `api/openapi.json` | jika `profile=full`; sekali; lalu milik Anda | Kontrak yang diekspor untuk klien, dibangkitkan dari api/openapi.yaml |
| `api/openapi.yaml` | jika `profile=full`; sekali; lalu milik Anda | The contract of this service: every route and every error code a client can receive. |
| `cmd/api/main.go` | jika `profile=full`; sekali; lalu milik Anda | Command api serves the HTTP API: configuration from the environment, the problem-type check, one pool, one server with every timeout set, and a graceful shutdown on SIGINT or SIGTERM. |
| `cmd/openapi/main.go` | jika `profile=full`; sekali; lalu milik Anda | Command openapi writes the contract clients generate from (api/openapi.json) from the spec the server embeds. |
| `db/roles.sql` | jika `profile=full`; sekali; lalu milik Anda | Role database: migrator, layanan (hanya DML, beserta timeout-nya), dan role agen yang hanya membaca |
| `go.mod` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | Modul, versi Go-nya, dan baris tool yang mem-pin generator dan pemeriksa |
| `go.sum` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | Checksum modul-modul go.mod |
| `internal/apperr/codes.go` | jika `profile=full`; sekali; lalu milik Anda | Package apperr holds the closed set of error codes a client can receive and the one writer that turns an error into an RFC 9457 problem response. |
| `internal/apperr/contract_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests that api/openapi.yaml publishes the registry: the code enum and the problem-type base. |
| `internal/apperr/error.go` | jika `profile=full`; sekali; lalu milik Anda | The domain error: a registered code, a detail a client may see, and what only the logs see. |
| `internal/apperr/payload_codes.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract's refusals (.claude/PAYLOAD-CONTRACT.md § Refusals and error codes): the codes internal/httpapi answers a failed envelope with. |
| `internal/apperr/registry_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests that every registered code is declared once, raised somewhere, and never minted elsewhere. |
| `internal/apperr/scan_test.go` | jika `profile=full`; sekali; lalu milik Anda | The go/ast helpers the registry test reads the module with. |
| `internal/apperr/types.go` | jika `profile=full`; sekali; lalu milik Anda | Problem types: the base every problem's type starts with, and the check main runs on it. |
| `internal/apperr/types_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for the problem-type base check and the type a code mints. |
| `internal/apperr/write.go` | jika `profile=full`; sekali; lalu milik Anda | The one writer of error responses: RFC 9457 bodies with the request ID. |
| `internal/apperr/write_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for the problem writer: codes, statuses, the request ID, and no internal detail. |
| `internal/config/config.go` | jika `profile=full`; sekali; lalu milik Anda | Package config reads the process configuration from the environment, once, at startup. |
| `internal/config/config_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for the configuration reader: defaults, every variable, and the first bad one. |
| `internal/config/payload.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract's variables (.claude/PAYLOAD-CONTRACT.md § Keys): read here, the only reader of the environment, and parsed by internal/payload's NewEdge. |
| `internal/config/payload_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the payload contract's variables: read as they are, and never logged. |
| `internal/httpapi/api.gen.go` | jika `profile=full`; sekali; lalu milik Anda | Package httpapi provides primitives to interact with the openapi HTTP API. |
| `internal/httpapi/fallback.go` | jika `profile=full`; sekali; lalu milik Anda | The 404 and 405 answers as problems, instead of ServeMux's plain text. |
| `internal/httpapi/generate.go` | jika `profile=full`; sekali; lalu milik Anda | The generator lines: the server code and the contract clients generate from both come from api/openapi.yaml. |
| `internal/httpapi/handler_size_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests that every handler body stays at 15 code lines or fewer. |
| `internal/httpapi/handlers.go` | jika `profile=full`; sekali; lalu milik Anda | The handlers: one method per operation in api/openapi.yaml. |
| `internal/httpapi/middleware.go` | jika `profile=full`; sekali; lalu milik Anda | The middleware around the routes: request ID, access log, panic recovery, body limit. |
| `internal/httpapi/payload.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract around the routes (.claude/PAYLOAD-CONTRACT.md): a sealed request body is opened before the validator reads it, and the answer is sealed after the handler wrote it, so no handler, service or schema ever sees an envelope. |
| `internal/httpapi/payload_helpers_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Test helpers for the payload middleware: a service edge, a client that seals as a browser or an app would, and the chain the middleware sits in. |
| `internal/httpapi/payload_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the payload middleware in the chain it sits in: sealed both ways for a client and for a server caller, what passes through, and every refusal as a plaintext problem. |
| `internal/httpapi/payload_writer.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The writer that holds an answer on a sealed route until it is whole, then seals or refuses it. |
| `internal/httpapi/payload_writer_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the answer on a sealed route: what is sealed, what goes out as it is, and what is refused. |
| `internal/httpapi/router.go` | jika `profile=full`; sekali; lalu milik Anda | Package httpapi is the HTTP layer: the server oapi-codegen generates from api/openapi.yaml, the handlers that implement it, and the middleware around them. |
| `internal/httpapi/router_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests through the whole router: routes, fallbacks, handler errors and panics. |
| `internal/httpapi/server.go` | jika `profile=full`; sekali; lalu milik Anda | The HTTP server with every timeout set, and the export of the embedded spec. |
| `internal/httpapi/server_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for the server constructor and the spec export. |
| `internal/httpapi/spec_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests that every operation in the spec declares the errors the router can answer. |
| `internal/httpapi/unreadable_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for the answer to a request the generated code cannot bind. |
| `internal/httpapi/validate.go` | jika `profile=full`; sekali; lalu milik Anda | Request validation against the spec, before any handler reads the request. |
| `internal/httpapi/validate_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for request validation: fields, rules, unreadable and oversized bodies. |
| `internal/logging/logging.go` | jika `profile=full`; sekali; lalu milik Anda | Package logging builds the process logger and carries the request ID through a context. |
| `internal/logging/logging_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for the logger and the request ID in a context. |
| `internal/payload/base64.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Bytes on the wire: unpadded base64url out; base64url or standard base64 in, as every copy reads it. |
| `internal/payload/base64_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests that the codec writes unpadded base64url and reads what every other copy reads. |
| `internal/payload/boundary_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests that the payload core stays behind the transport (AGENTS.md Rule 29): only internal/httpapi and cmd/ import internal/payload, so no handler, service or store ever sees an envelope, and the core itself imports no net/http. |
| `internal/payload/cipher.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The one cipher on the wire: AES-256-GCM with a fresh 96-bit nonce per seal and the 128-bit tag after the ciphertext. |
| `internal/payload/cipher_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the cipher: AES-256 only, a fresh nonce per seal, and one refusal for every failure. |
| `internal/payload/codec.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | A JSON body into an envelope and back: the one place that decides the order of the checks. |
| `internal/payload/codec_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for sealing and opening: the round trip, and each refusal in the order the checks run. |
| `internal/payload/ecdh.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Key agreement for clients that can hold no shared secret: a browser, an installed app. |
| `internal/payload/ecdh_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for key agreement: the server key's import, the client point's checks, and both sides deriving one key. |
| `internal/payload/edge.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The contract at this service's edge: the key one exchange uses, opening what a caller sealed and sealing what this service answers. |
| `internal/payload/edge_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the edge as internal/httpapi uses it: the settings it refuses, the handshake, and an exchange with a client key and with the key ring. |
| `internal/payload/envelope.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Package payload is the payload contract's core (.claude/PAYLOAD-CONTRACT.md): the envelope and its cipher, key agreement with browsers and apps, key rings for server callers, the strict/off switch and the endpoint registry generated from the spec. |
| `internal/payload/envelope_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the wire format: the AAD strings, the exact envelope shape, and the freshness window. |
| `internal/payload/errors.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The closed set of ways an envelope fails to become a body: a code for the wire, a message for the log. |
| `internal/payload/helpers_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Test material: keys from fixed labels (placeholder bytes, never a real key) and a fixed clock. |
| `internal/payload/keyring.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Pre-shared keys for server callers, which never reach a browser or an app. |
| `internal/payload/keyring_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the key ring: blank slots, rotation, and refusals that name the variable, never the key. |
| `internal/payload/mode.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The switch: whether this service enforces the contract. |
| `internal/payload/mode_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the switch: the environment wins, then the committed file, then strict; off never in production; a typo is refused instead of read as strict. |
| `internal/payload/policy.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The registry's types. |
| `internal/payload/policy_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests for the policies, the codes, and the registry accessor. |
| `internal/payload/registry.gen.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Code generated by scripts/generate/payload-registry.mjs. |
| `internal/payload/vectors_test.go` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Tests this copy against the shared known answers, scripts/check/payload-vectors.json: the AAD strings byte for byte, every ciphertext opened, every replay refused, and the key agreement derived from both sides. |
| `internal/postgres/main_test.go` | jika `profile=full`; sekali; lalu milik Anda | The test database follows the branch's migrations before any test of this package runs. |
| `internal/postgres/pool.go` | jika `profile=full`; sekali; lalu milik Anda | Package postgres owns the connection pool and the stores that adapt sqlc's queries to the interfaces the modules declare. |
| `internal/postgres/pool_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests for the pool: its bounds, its refusals, and the role it runs as. |
| `internal/postgres/pooler_test.go` | jika `profile=full`; sekali; lalu milik Anda | Tests of the service's pool behind a transaction pooler; only the quality gate builds them. |
| `payload.config.json` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Sakelar kontrak payload (strict, di-commit), pengecualian rute beserta alasannya, dan repo peer yang ikut diperiksa |
| `scripts/check/ci-env.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Runs a command with the environment CI's unit tests get, and nothing else: PATH, HOME, TMPDIR, the locale, CI=true and CI's test variables. |
| `scripts/check/coverage-exempt.txt` | jika `profile=full`; sekali; lalu milik Anda | Files the per-file coverage check leaves out (.claude/rules/go/coverage.md), one glob per line in a closed category: `# composition root: &lt;why&gt;` or `# generated: &lt;why&gt;`. |
| `scripts/check/coverage-per-file.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Coverage per file: every measured file at 100%, in the metrics its toolchain reports. |
| `scripts/check/coverage-policy.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: refuses a coverage gate that was weakened. |
| `scripts/check/coverage.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Coverage gate (Rule 25, .claude/rules/go/coverage.md): every package's tests, with the race detector, against a real PostgreSQL, then 100% of statements in every hand-written file. |
| `scripts/check/endpoints.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Route-literal gate (Rule 10). |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates: `bash scripts/check/gates.sh` runs them, and so does .githooks/pre-commit. |
| `scripts/check/generated.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Generated-code gate. |
| `scripts/check/lint.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Lint gate: golangci-lint over the whole module with .golangci.yml, at the version scripts/check/tools.env pins. |
| `scripts/check/migrations.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Migration gate for goose SQL files in db/migrations (Rules 11 and 12). |
| `scripts/check/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | The static half of the payload contract for the Go, Rust and Swift stacks (.claude/PAYLOAD-CONTRACT.md). |
| `scripts/check/payload-vectors.json` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Vektor uji bersama yang wajib dibuka dan ditolak setiap implementasi envelope, termasuk kesepakatan kuncinya; tidak pernah dibuat ulang agar lolos |
| `scripts/check/pooler.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Pooler check: the service's own pool behind a transaction pooler (PgBouncer). |
| `scripts/check/tools.env` | jika `profile=full`; sekali; lalu milik Anda | The tool versions outside go.mod that the gates and the quality gate pin. |
| `scripts/generate/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Writes the payload registry from the OpenAPI document and payload.config.json. |
| `scripts/generate/payload-server-key.mjs` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Makes a new P-256 key pair for the payload contract's key agreement, in the form PAYLOAD_SERVER_JWK holds: base64url of the UTF-8 JWK text {kty, crv, d, x, y}. |
| `scripts/lib/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | The payload registry's shared half for the Go, Rust and Swift stacks. |
| `sqlc.yaml` | jika `profile=full`; sekali; lalu milik Anda | sqlc: the Go in internal/postgres/db is generated from the SQL in db/queries, type-checked against the schema the goose migrations build (it reads them in name order and ignores their Down parts). |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (10 baris) | `.env`, `.env.*`, `!.env.ci.example`, `!.env.*.example`, `.envrc`, `.serena/`, `.skillspector/`, `/bin/`, `/coverage/`, `*.test` |
| `go.mod` | manual: draft menyebut `_kit/snippets/go.mod.tools` | |

</details>

<details>
<summary><strong>agent-be-hono</strong>: 95 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/ANALYTICS.example.md` | jika `profile=full`, `analytics=yes`; sync menjaganya tetap terbaru | Analytics — Read API Access |
| `.claude/PAYLOAD-CONTRACT.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract: Sealed Bodies and One Endpoint Registry |
| `.claude/SERENA-WORKSPACE.example.md` | jika `profile=full`, `serena-workspace=yes`; sync menjaganya tetap terbaru | Serena — Multi-Repo Workspace Scoping |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/a-check-that-matches-nothing-passes.md` | jika `profile=full`; sync menjaganya tetap terbaru | A check whose scanner matches nothing reports success |
| `.claude/anti-patterns/auth-cookie-cache-outlives-revocation.md` | jika `profile=full`; sync menjaganya tetap terbaru | A revoked session keeps working until its cookie cache ages out |
| `.claude/anti-patterns/better-auth-account-endpoints-are-gated.md` | jika `profile=full`; sync menjaganya tetap terbaru | Better Auth's account endpoints are gated in ways the client does not show |
| `.claude/anti-patterns/better-auth-list-option-replaces-defaults.md` | jika `profile=full`; sync menjaganya tetap terbaru | A Better Auth plugin's list option replaces its defaults, it does not extend them |
| `.claude/anti-patterns/better-auth-passkey-quirks.md` | jika `profile=full`; sync menjaganya tetap terbaru | Passkeys: a dismissed prompt is an error, and user verification is not enforced |
| `.claude/anti-patterns/better-auth-user-hook-runs-first.md` | jika `profile=full`; sync menjaganya tetap terbaru | better-auth runs your `hooks.after` first, then lets a plugin overwrite it |
| `.claude/anti-patterns/bun-mock-module-is-process-wide.md` | jika `profile=full`; sync menjaganya tetap terbaru | `mock.module` is process-wide, and bun versions disagree on file order |
| `.claude/anti-patterns/gateway-cancel-result-is-not-the-state.md` | jika `profile=full`; sync menjaganya tetap terbaru | A payment gateway's cancel result is not the state of the payment |
| `.claude/anti-patterns/postgres-max-1-pool.md` | jika `profile=full`; sync menjaganya tetap terbaru | `postgres(url, { max: 1 })` outside a migration runner |
| `.claude/anti-patterns/queue-job-id-cannot-contain-colon.md` | jika `profile=full`; sync menjaganya tetap terbaru | A custom BullMQ job id with a `:` in it is never queued |
| `.claude/anti-patterns/rate-limit-double-next.md` | jika `profile=full`; sync menjaganya tetap terbaru | `await next()` inside a middleware's own try/catch |
| `.claude/anti-patterns/session-rows-are-a-mirror-not-the-session.md` | jika `profile=full`; sync menjaganya tetap terbaru | Deleting a `session` row does not end the session |
| `.claude/docs/code-review-checklist.md` | jika `profile=full`; sekali; lalu milik Anda | Code Review Checklist |
| `.claude/docs/lint-config.md` | jika `profile=full`; sync menjaganya tetap terbaru | Why the lint and format configs say what they say |
| `.claude/rules/backend/drizzle.md` | jika `profile=full`; sync menjaganya tetap terbaru | Drizzle ORM Conventions |
| `.claude/rules/backend/hono.md` | jika `profile=full`; sync menjaganya tetap terbaru | Hono + `@hono/zod-openapi` Patterns |
| `.claude/rules/backend/performance.md` | jika `profile=full`; sync menjaganya tetap terbaru | Backend Performance |
| `.claude/rules/backend/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Backend Testing Conventions |
| `.claude/rules/common/error-codes.md` | jika `profile=full`; sync menjaganya tetap terbaru | Error codes |
| `.claude/rules/common/patterns.md` | jika `profile=full`; sync menjaganya tetap terbaru | Common Patterns |
| `.claude/rules/common/payload-contract.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract (short form) |
| `.claude/rules/common/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Testing Requirements |
| `.claude/rules/typescript/coverage.md` | jika `profile=full`; sync menjaganya tetap terbaru | COVER — Test Coverage (TypeScript) |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.claude/test-preload.example.ts` | jika `profile=full`; sync menjaganya tetap terbaru | EXAMPLE — copy to `src/test/preload.ts` in the consuming repo and delete the clients it does not have. |
| `.dockerignore` | jika `profile=full`; sekali; lalu milik Anda | The build context holds only what the image builds from. |
| `.env.ci.example` | jika `profile=full`; sekali; lalu milik Anda | The variables the unit tests get in CI, and locally through scripts/check/ci-env.sh: dummy values only, never a real secret. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/PULL_REQUEST_TEMPLATE/dev.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk pekerjaan yang masuk ke dev |
| `.github/PULL_REQUEST_TEMPLATE/promotion.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk promosi dev ke prod |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-be-hono:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yml` | jika `profile=full`, `ci-gate=yes`; sync menjaganya tetap terbaru | The gate's steps live in agent-config-kit's reusable workflow, pinned to one commit. |
| `.husky/pre-commit` | jika `profile=full`; sekali; lalu milik Anda | Menjalankan gate pada file yang di-stage sebelum setiap commit |
| `.oxfmtrc.json` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan formatter oxfmt |
| `.oxlintignore` | jika `profile=full`; sekali; lalu milik Anda | Path yang dilewati linter |
| `.oxlintrc.json` | jika `profile=full`; sekali; lalu milik Anda | Aturan lint oxlint; alasannya ada di .claude/docs/lint-config.md |
| `AGENTS.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | AGENTS.md — &lt;Project Name&gt; BE |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | &lt;Project Name&gt; BE — Claude Code Config |
| `SSOT.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | SSOT.md — `&lt;repo-name&gt;` |
| `bunfig.toml` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan tes Bun, termasuk preload tes |
| `knip.ts` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan dead code untuk knip |
| `payload.config.json` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Sakelar kontrak payload (strict, di-commit), pengecualian rute beserta alasannya, dan repo peer yang ikut diperiksa |
| `scripts/check/ci-env.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Runs a command with the environment CI's unit tests get, and nothing else: PATH, HOME, TMPDIR, the locale, CI=true and CI's test variables. |
| `scripts/check/constants.config.json` | jika `profile=full`; sekali; lalu milik Anda | Tempat tiap jenis identifier berada, untuk pemeriksa konstanta |
| `scripts/check/constants.ts` | jika `profile=full`; sync menjaganya tetap terbaru | One home per identifier, enforced (AGENTS.md § G, "One home per identifier"). |
| `scripts/check/coverage-files.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Every source file must be loaded by at least one test. |
| `scripts/check/coverage-policy.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: refuses a coverage gate that was weakened. |
| `scripts/check/crypto-interop.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Proves this repo's payload cipher still speaks the shared wire format (.claude/PAYLOAD-CONTRACT.md § Tests and interop). |
| `scripts/check/dockerfile.ts` | jika `profile=full`; sync menjaganya tetap terbaru | The production image builds what the quality gate validated. |
| `scripts/check/endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | The static half of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates: `bash scripts/check/gates.sh` runs them, and so does .husky/pre-commit. |
| `scripts/check/index-coverage.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Foreign-key index gate (AGENTS.md §H Rule 32). |
| `scripts/check/migrations.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Migration drift gate. |
| `scripts/check/module-mocks.ts` | jika `profile=full`; sekali; lalu milik Anda | MOCK — a module replacement must not reach the files that did not ask for one. |
| `scripts/check/openapi.ts` | jika `profile=full`; sync menjaganya tetap terbaru | The OpenAPI document builds, describes at least one route, publishes the Problem contract, and equals the committed openapi.json. |
| `scripts/check/payload-vectors.json` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Vektor uji bersama yang wajib dibuka dan ditolak setiap implementasi envelope, termasuk kesepakatan kuncinya; tidak pernah dibuat ulang agar lolos |
| `scripts/generate/endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Writes the generated half of the endpoint registry from the OpenAPI spec and the exemptions in payload.config.json (.claude/PAYLOAD-CONTRACT.md § Registry). |
| `scripts/generate/openapi.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Writes the OpenAPI document the app declares to openapi.json (`bun run spec:export`). |
| `scripts/lib/openapi-document.ts` | jika `profile=full`; sync menjaganya tetap terbaru | The OpenAPI document the app declares, built from `src/app.ts` without starting a server. |
| `scripts/lib/openapi-endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | The payload contract's configuration, and the endpoint registry an OpenAPI document implies. |
| `scripts/lib/payload-agreement.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | The key-agreement half of the shared payload vectors, which scripts/check/crypto-interop.ts runs beside the AES vectors (.claude/PAYLOAD-CONTRACT.md § Tests and interop). |
| `scripts/lib/source-scan.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Reading a source tree the way the payload checks need it: every TypeScript file, with comments and API prose blanked so a sentence that names a route is never read as code, and JSON compared by meaning rather than by formatting. |
| `src/lib/endpoints/__tests__/endpoints.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the endpoint registry: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/endpoints/endpoints.generated.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Generated from `openapi.json` by `scripts/generate/endpoints.ts`. |
| `src/lib/endpoints/endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Every route this service serves, and what happens to its payload (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/aes-gcm.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the AES-256-GCM layer: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/base64url.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for base64url and UTF-8 helpers: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/codec.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for sealing and opening JSON envelopes: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/ecdh.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for browser key agreement: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/envelope.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the envelope shape, freshness and AAD builders: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/errors.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the payload error codes: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/key-ring.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for pre-shared key rings: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/mode.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the strict/off switch: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/policy.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for policies and the endpoint matcher: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/refusal.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the payload refusal: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/__tests__/vectors.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for this copy against the shared test vectors: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/aes-gcm.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The one cipher on the wire: AES-256-GCM through WebCrypto. |
| `src/lib/payload/base64url.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Bytes on the wire: base64url and UTF-8, the same way in the browser, on Node and on Bun. |
| `src/lib/payload/codec.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | A JSON body into an envelope and back: the one place that decides the order of operations. |
| `src/lib/payload/ecdh.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Key agreement for the browser hop, where there is no secret the browser could hold. |
| `src/lib/payload/envelope.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The wire format: what an envelope is, and what its ciphertext is bound to. |
| `src/lib/payload/errors.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The closed set of ways an envelope can fail to become a payload. |
| `src/lib/payload/key-ring.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Pre-shared keys for server-to-server hops, which never reach a browser. |
| `src/lib/payload/mode.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The switch: whether this service enforces the payload contract. |
| `src/lib/payload/policy.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The endpoint registry's types, and the one place that decides what a policy seals. |
| `src/lib/payload/refusal.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The plaintext answer to a payload failure: problem+json whose type is minted from the code. |
| `src/middlewares/__tests__/payload.middleware.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the Hono payload middleware: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/middlewares/payload.middleware.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The payload contract at this service's edge (.claude/PAYLOAD-CONTRACT.md). |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (14 baris) | `.env`, `.env.*.local`, `.env.development`, `.env.local`, `.env.production`, `.env.staging`, `.env.test`, `.envrc`, `.serena/`, `.skillspector/`, `/coverage`, `build/`, `dist/`, `node_modules/` |
| `package.json` | hanya script yang belum ada: check:constants, check:dockerfile, check:coverage-policy, check:dead-code, check:folder-shape, check:terms, check:mocks, db:generate, fl, fl:ci, format, format:check, lint, test:coverage, type-check, check:crypto-interop, check:endpoints, check:openapi, generate:endpoints, spec:export | `scripts` |

</details>

<details>
<summary><strong>agent-deploy</strong>: 6 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.github/workflows/deploy.yml` | jika `deploy-on-merge=yes`; sync menjaganya tetap terbaru | Deploys when a pull request is merged into prod, installed by /agent-deploy:setup when you answer deploy-on-merge=yes. |
| `.github/workflows/strip-ai.yml` | jika `strip-ai=yes`; sync menjaganya tetap terbaru | Strips the agent config from prod after each merge, installed by /agent-deploy:setup when you answer strip-ai=yes. |
| `scripts/deploy/trigger-deploy.sh` | jika `webhook=yes`; sync menjaganya tetap terbaru | trigger-deploy.sh: start a deploy by POSTing to the deploy platform's webhook, and fail loudly when the platform declines it. |
| `scripts/deploy/verify-deploy.sh` | selalu; sync menjaganya tetap terbaru | verify-deploy.sh: smoke-test a live deploy from the outside, on any host. |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |

</details>

<details>
<summary><strong>agent-docs-nextra</strong>: 42 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/ANALYTICS.example.md` | jika `profile=full`, `analytics=yes`; sekali; lalu milik Anda | Analytics — Read API Access |
| `.claude/agent-config.json` | jika `profile=lite` / `profile=full`, `generated-pages=yes`; sekali; lalu milik Anda | Pengaturan hook untuk stack ini, seperti generatedPaths atau migrationsDirs |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/a-check-that-matches-nothing-passes.md` | jika `profile=full`; sync menjaganya tetap terbaru | A check whose scanner matches nothing reports success |
| `.claude/anti-patterns/bun-build-vs-bun-run-build.md` | jika `profile=full`; sync menjaganya tetap terbaru | `bun &lt;name&gt;` ≠ `bun run &lt;name&gt;`, for `build` and for `test` |
| `.claude/anti-patterns/commit-message-skip-ci-substring.md` | jika `profile=full`; sync menjaganya tetap terbaru | The skip-CI marker anywhere in a commit message silences every workflow |
| `.claude/anti-patterns/git-apply-check-passes-then-deletes.md` | jika `profile=full`; sync menjaganya tetap terbaru | `git apply --check` passes, then the patch deletes the files |
| `.claude/anti-patterns/max-lines-skips-blanks-and-comments.md` | jika `profile=full`; sync menjaganya tetap terbaru | `wc -l` disagrees with the `max-lines` rule, and only the rule decides |
| `.claude/anti-patterns/nextra-zod-v4-bug.md` | jika `profile=full`; sync menjaganya tetap terbaru | Nextra 4.6.x — Zod v4 LayoutPropsSchema bug |
| `.claude/anti-patterns/nodejs-25-webstorage-ssr.md` | jika `profile=full`; sync menjaganya tetap terbaru | Node.js 25 — Broken localStorage breaks Next.js SSR |
| `.claude/anti-patterns/oxfmt-rewrites-generated-files.md` | jika `profile=full`; sync menjaganya tetap terbaru | The formatter rewrites generated files unless it ignores them |
| `.claude/anti-patterns/shared-git-index-across-sessions.md` | jika `profile=full`; sync menjaganya tetap terbaru | One checkout, several sessions, one `.git/index` |
| `.claude/docs/code-review-checklist.md` | jika `profile=full`; sekali; lalu milik Anda | Code Review Checklist |
| `.claude/rules/docs-site/content.md` | jika `profile=full`; sekali; lalu milik Anda | Docs site content |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.env.development.example` | jika `profile=full`; sekali; lalu milik Anda | Development environment template for this docs site. |
| `.env.production.example` | jika `profile=full`; sekali; lalu milik Anda | Production environment template for this docs site. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/PULL_REQUEST_TEMPLATE/dev.md` | jika `profile=full`; sekali; lalu milik Anda | Template pull request untuk pekerjaan yang masuk ke dev |
| `.github/PULL_REQUEST_TEMPLATE/promotion.md` | jika `profile=full`; sekali; lalu milik Anda | Template pull request untuk promosi dev ke prod |
| `.github/scripts/check-comment-blocks.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Caps consecutive comment runs under .github/ at 2 lines; shebangs are exempt. |
| `.github/scripts/check-comment-style.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Comment standard: `//` is reserved for directives (ts-expect-error, oxlint-disable, |
| `.github/workflows/changelog.yaml` | jika `profile=full`, `ci-pipeline=yes`; sekali; lalu milik Anda | Generate Content |
| `.github/workflows/ci-cd.yaml` | jika `profile=full`, `ci-pipeline=yes`; sync menjaganya tetap terbaru | CI/CD Pipeline |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-docs-nextra:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yaml` | jika `profile=full`; sync menjaganya tetap terbaru | The gate's steps live in agent-config-kit's reusable workflow, pinned to one commit. |
| `.github/workflows/react-doctor.yml` | jika `profile=full`, `react-doctor=yes`; sync menjaganya tetap terbaru | React Doctor: security, performance, correctness, accessibility, and architecture checks for React. |
| `.husky/pre-commit` | jika `profile=full`; sync menjaganya tetap terbaru | Menjalankan gate pada file yang di-stage sebelum setiap commit |
| `.oxfmtrc.json` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan formatter oxfmt |
| `.oxlintignore` | jika `profile=full`; sekali; lalu milik Anda | Path yang dilewati linter |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | CLAUDE.md — `&lt;Project Name&gt;` Docs |
| `doctor.config.json` | jika `profile=full`, `react-doctor=yes`; sekali; lalu milik Anda | Pengaturan React Doctor (dead code diserahkan ke knip) |
| `knip.ts` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan dead code untuk knip |
| `oxlint.json` | jika `profile=full`; sekali; lalu milik Anda | Aturan lint oxlint; alasannya ada di .claude/docs/lint-config.md |
| `scripts/check/audit.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Security audit gate — wraps `bun audit --json`. |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates: `bash scripts/check/gates.sh` runs them, and so does .husky/pre-commit. |
| `scripts/next/env.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Environment file bootstrap and preflight. |
| `scripts/next/run.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Menjalankan binary Next.js lokal, menambahkan --no-experimental-webstorage hanya pada versi Node yang punya flag itu |
| `wrangler.example.jsonc` | jika `profile=full`, `ci-pipeline=yes`; sekali; lalu milik Anda | Copy to wrangler.jsonc and fill in the three placeholders; ci-cd.yaml deploys with it. |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (12 baris) | `.env`, `.env.local`, `.env.development`, `.env.production`, `.env.*.local`, `node_modules/`, `.next/`, `out/`, `*.tsbuildinfo`, `.wrangler/`, `app-source/`, `.generation-marker` |
| `package.json` | hanya script yang belum ada: env:init, format, fl, fl:ci, type-check, check:dead-code | `scripts` |

</details>

<details>
<summary><strong>agent-fe-nextjs</strong>: 146 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/ANALYTICS.example.md` | jika `profile=full`; sekali; lalu milik Anda | Analytics — Read API Access |
| `.claude/PAYLOAD-CONTRACT.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract: Sealed Bodies and One Endpoint Registry |
| `.claude/SERENA-WORKSPACE.example.md` | jika `profile=full`; sekali; lalu milik Anda | Serena — Shared Multi-Repo Workspace Scoping |
| `.claude/agent-config.json` | jika `profile=full`, `i18n=yes`; sekali; lalu milik Anda | Pengaturan hook untuk stack ini, seperti generatedPaths atau migrationsDirs |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/auth-cookie-cache-outlives-revocation.md` | jika `profile=full`; sync menjaganya tetap terbaru | A revoked session keeps working until its cookie cache ages out |
| `.claude/anti-patterns/better-auth-account-endpoints-are-gated.md` | jika `profile=full`; sync menjaganya tetap terbaru | Better Auth's account endpoints are gated in ways the client does not show |
| `.claude/anti-patterns/better-auth-passkey-quirks.md` | jika `profile=full`; sync menjaganya tetap terbaru | Passkeys: a dismissed prompt is an error, and user verification is not enforced |
| `.claude/anti-patterns/bodiless-request-is-an-empty-stream.md` | jika `profile=full`; sync menjaganya tetap terbaru | A bodiless request arrives as an empty stream, not `null` |
| `.claude/anti-patterns/bun-build-vs-bun-run-build.md` | jika `profile=full`; sync menjaganya tetap terbaru | `bun &lt;name&gt;` ≠ `bun run &lt;name&gt;` — build **and** test |
| `.claude/anti-patterns/coverage-allowlist-hides-files.md` | jika `profile=full`; sync menjaganya tetap terbaru | A named-file coverage allowlist cannot report what is missing from it |
| `.claude/anti-patterns/cropper-letterboxes-and-caps-the-crop-area.md` | jika `profile=full`; sync menjaganya tetap terbaru | An image cropper's crop circle will not sit flush with its stage |
| `.claude/anti-patterns/deploy-platform-env-is-encrypted-at-rest.md` | jika `profile=full`; sync menjaganya tetap terbaru | A deploy platform that stores app env encrypted: never write it with SQL |
| `.claude/anti-patterns/dialog-inline-maxwidth-drops-ua-gutter.md` | jika `profile=full`; sync menjaganya tetap terbaru | An inline `maxWidth` on `&lt;dialog&gt;` removes the browser's edge gutter |
| `.claude/anti-patterns/fixed-popover-in-contained-ancestor-lands-offset.md` | jika `profile=full`; sync menjaganya tetap terbaru | A `position: fixed` pop-up inside a contained or transformed ancestor lands offset |
| `.claude/anti-patterns/git-apply-check-passes-then-deletes.md` | jika `profile=full`; sync menjaganya tetap terbaru | `git apply --check` passes, then the patch deletes the files |
| `.claude/anti-patterns/i18n-template-key-blinds-namespace.md` | jika `profile=full`; sync menjaganya tetap terbaru | One template key blinds the unused-key check for a whole namespace |
| `.claude/anti-patterns/jsdom-min-in-inline-style-breaks-getbyrole.md` | jika `profile=full`; sync menjaganya tetap terbaru | jsdom throws on `min()` in an inline style, and every `getByRole` in that tree fails |
| `.claude/anti-patterns/lightningcss-keeps-only-the-prefixed-backdrop-filter.md` | jika `profile=full`; sync menjaganya tetap terbaru | Writing both `backdrop-filter` forms can leave only the `-webkit-` one |
| `.claude/anti-patterns/live-session-flip-skips-flow-steps.md` | jika `profile=full`; sync menjaganya tetap terbaru | A live session refetch skips the auth flow's own steps |
| `.claude/anti-patterns/max-lines-skips-blanks-and-comments.md` | jika `profile=full`; sync menjaganya tetap terbaru | `wc -l` disagrees with the `max-lines` gate, and only the gate decides |
| `.claude/anti-patterns/nextjs-page-level-shell-loading-flashes-chrome.md` | jika `profile=full`; sync menjaganya tetap terbaru | A shell rendered by `page.tsx` turns every `loading.tsx` into a chrome flash |
| `.claude/anti-patterns/nodejs-25-webstorage-ssr.md` | jika `profile=full`; sync menjaganya tetap terbaru | Node.js 25 — Broken localStorage breaks Next.js SSR |
| `.claude/anti-patterns/openapi-change-needs-every-consumer-regenerated.md` | jika `profile=full`; sync menjaganya tetap terbaru | A spec change breaks the consumer you are not looking at |
| `.claude/anti-patterns/oxfmt-rewrites-generated-files.md` | jika `profile=full`; sync menjaganya tetap terbaru | oxfmt rewrites generated files unless they are ignored |
| `.claude/anti-patterns/parity-guard-compares-a-proxy.md` | jika `profile=full`; sync menjaganya tetap terbaru | A parity guard that compares a proxy sees nothing |
| `.claude/anti-patterns/promise-finally-rethrows.md` | jika `profile=full`; sync menjaganya tetap terbaru | `void promise.finally(fn)` does not swallow the rejection |
| `.claude/anti-patterns/react-compiler-memoises-tanstack-table.md` | jika `profile=full`; sync menjaganya tetap terbaru | React Compiler reuses a TanStack Table subtree forever |
| `.claude/anti-patterns/shared-git-index-across-sessions.md` | jika `profile=full`; sync menjaganya tetap terbaru | One checkout, several sessions, one `.git/index` |
| `.claude/anti-patterns/skeleton-height-drifts-from-real-row.md` | jika `profile=full`; sync menjaganya tetap terbaru | A skeleton's height drifts from the component it replaces |
| `.claude/anti-patterns/smooth-scroll-races-layout-shift.md` | jika `profile=full`; sync menjaganya tetap terbaru | A smooth scroll started before a layout-shifting state change gets visually undone |
| `.claude/anti-patterns/tailwind-raw-var-without-theme-mirror.md` | jika `profile=full`; sync menjaganya tetap terbaru | A Tailwind v4 colour class can name a token that has no `@theme` mirror |
| `.claude/anti-patterns/tolocalestring-ignores-app-locale.md` | jika `profile=full`; sync menjaganya tetap terbaru | `toLocaleString()` follows the runtime locale, not the app's |
| `.claude/anti-patterns/unlayered-css-beats-tailwind-layers.md` | jika `profile=full`; sync menjaganya tetap terbaru | One unlayered rule beats every Tailwind utility |
| `.claude/anti-patterns/unmapped-error-code-makes-the-ui-lie.md` | jika `profile=full`; sync menjaganya tetap terbaru | An unmapped error code makes the UI lie about which layer failed |
| `.claude/anti-patterns/unreachable-guard-vs-100-percent-branches.md` | jika `profile=full`; sync menjaganya tetap terbaru | A guard nothing can reach, against a 100% branch threshold |
| `.claude/anti-patterns/usemutation-result-defeats-memo.md` | jika `profile=full`; sync menjaganya tetap terbaru | The `useMutation` result object defeats a measured `memo()` |
| `.claude/anti-patterns/v8-negative-branch-counts.md` | jika `profile=full`; sync menjaganya tetap terbaru | v8 coverage reports a negative branch count for an `if` whose body exits |
| `.claude/anti-patterns/vitest-hook-return-value-is-a-teardown.md` | jika `profile=full`; sync menjaganya tetap terbaru | A concise `beforeEach` arrow turns your mock into a teardown |
| `.claude/docs/code-review-checklist.md` | jika `profile=full`; sync menjaganya tetap terbaru | Code Review Checklist |
| `.claude/docs/lint-config.md` | jika `profile=full`; sync menjaganya tetap terbaru | Why the lint and format configs say what they say |
| `.claude/docs/pre-promote-audit.md` | jika `profile=full`; sekali; lalu milik Anda | Pre-Promote Quality Audit |
| `.claude/docs/standards/dialog-content.md` | jika `profile=full`, `dialogs=yes`; sync menjaganya tetap terbaru | DESC — Dialog Description Standard |
| `.claude/docs/standards/file-organization.md` | jika `profile=full`; sync menjaganya tetap terbaru | ORG — File Organization Standard |
| `.claude/docs/standards/responsive.md` | jika `profile=full`, `responsive=yes`; sync menjaganya tetap terbaru | RESP — Responsive Layout Standard |
| `.claude/docs/standards/skeletons.md` | jika `profile=full`, `skeletons=yes`; sync menjaganya tetap terbaru | SKEL — Loading Skeleton Standard |
| `.claude/rules/common/error-codes.md` | jika `profile=full`; sync menjaganya tetap terbaru | Error codes |
| `.claude/rules/common/payload-contract.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract (short form) |
| `.claude/rules/typescript/conventions.md` | jika `profile=full`; sync menjaganya tetap terbaru | TypeScript Conventions |
| `.claude/rules/typescript/coverage.md` | jika `profile=full`; sync menjaganya tetap terbaru | COVER — Test Coverage (TypeScript) |
| `.claude/rules/web/data-fetching.md` | jika `profile=full`; sync menjaganya tetap terbaru | FETCH — No Request Waterfalls |
| `.claude/rules/web/dialog-content.md` | jika `profile=full`, `dialogs=yes`; sync menjaganya tetap terbaru | DESC — Dialog Description Standard |
| `.claude/rules/web/file-organization.md` | jika `profile=full`; sync menjaganya tetap terbaru | ORG — File Organization |
| `.claude/rules/web/responsive.md` | jika `profile=full`, `responsive=yes`; sync menjaganya tetap terbaru | RESP — Responsive Layout Standard |
| `.claude/rules/web/security.md` | jika `profile=full`; sync menjaganya tetap terbaru | Frontend Security |
| `.claude/rules/web/separation-of-concerns.md` | jika `profile=full`; sync menjaganya tetap terbaru | SOC — Separation of Concerns |
| `.claude/rules/web/skeletons.md` | jika `profile=full`, `skeletons=yes`; sync menjaganya tetap terbaru | SKEL — Loading Skeleton Standard |
| `.claude/rules/web/state-views.md` | jika `profile=full`, `state-views=yes`; sync menjaganya tetap terbaru | STATE — Empty and Error State Standard |
| `.claude/rules/web/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Frontend Testing |
| `.claude/rules/web/ui-conventions.md` | jika `profile=full`; sync menjaganya tetap terbaru | UI — Conventions |
| `.claude/serena-errors.md` | jika `profile=full`; sekali; lalu milik Anda | Serena Error Log |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.dockerignore` | jika `profile=full`; sekali; lalu milik Anda | The build context holds only what the image builds from. |
| `.env.development.example` | jika `profile=full`; sekali; lalu milik Anda | Development environment template. |
| `.env.production.example` | jika `profile=full`; sekali; lalu milik Anda | Production environment template. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/PULL_REQUEST_TEMPLATE/dev.md` | jika `profile=full`; sekali; lalu milik Anda | Template pull request untuk pekerjaan yang masuk ke dev |
| `.github/PULL_REQUEST_TEMPLATE/promotion.md` | jika `profile=full`; sekali; lalu milik Anda | Template pull request untuk promosi dev ke prod |
| `.github/scripts/check-comment-blocks.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Caps consecutive comment runs under .github/ at 2 lines; shebangs are exempt. |
| `.github/scripts/check-comment-style.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Comment standard: `//` is reserved for directives (ts-expect-error, oxlint-disable, |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-fe-nextjs:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yaml` | jika `profile=full`; sync menjaganya tetap terbaru | The pull-request quality gate for this Next.js app, installed by /agent-fe-nextjs:setup. |
| `.github/workflows/react-doctor.yml` | jika `profile=full`, `react-doctor-ci=yes`; sync menjaganya tetap terbaru | React Doctor: security, performance, correctness, accessibility, and architecture checks for React. |
| `.husky/pre-commit` | jika `profile=full`; sync menjaganya tetap terbaru | Menjalankan gate pada file yang di-stage sebelum setiap commit |
| `.oxfmtrc.json` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan formatter oxfmt |
| `.oxlintignore` | jika `profile=full`; sekali; lalu milik Anda | Path yang dilewati linter |
| `AGENTS.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | AGENTS.md — &lt;Project Name&gt; |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | &lt;Project Name&gt; FE — Claude Code Config |
| `DESIGN.example.md` | jika `profile=full`, `design-docs=yes`; sekali; lalu milik Anda | Design System: &lt;Project Name&gt; |
| `PRODUCT.example.md` | jika `profile=full`, `design-docs=yes`; sekali; lalu milik Anda | Product |
| `SSOT.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | SSOT.md — `&lt;Project Name&gt;` FE |
| `doctor.config.json` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan React Doctor (dead code diserahkan ke knip) |
| `knip.ts` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan dead code untuk knip |
| `oxlint.json` | jika `profile=full`; sekali; lalu milik Anda | Aturan lint oxlint; alasannya ada di .claude/docs/lint-config.md |
| `payload.config.json` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Sakelar kontrak payload (strict, di-commit), pengecualian rute beserta alasannya, dan repo peer yang ikut diperiksa |
| `scripts/check/audit.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Security audit gate — wraps `bun audit --json`. |
| `scripts/check/coverage-policy.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: refuses a coverage gate that was weakened. |
| `scripts/check/crypto-interop.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Proves this repo's payload cipher still speaks the shared wire format (.claude/PAYLOAD-CONTRACT.md § Tests and interop). |
| `scripts/check/dialog-desc.ts` | jika `profile=full`, `dialogs=yes`; sync menjaganya tetap terbaru | DESC — dialog description standard. |
| `scripts/check/dockerfile.ts` | jika `profile=full`; sync menjaganya tetap terbaru | The production image builds what the quality gate validated. |
| `scripts/check/endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | The static half of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `scripts/check/error-catch.ts` | jika `profile=full`; sync menjaganya tetap terbaru | No failure is swallowed without saying so (.claude/rules/common/error-codes.md). |
| `scripts/check/error-codes.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Every error code the API can send has a message here (.claude/rules/common/error-codes.md). |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates: `bash scripts/check/gates.sh` runs them, and so does .husky/pre-commit. |
| `scripts/check/hooks.ts` | jika `profile=full`; sync menjaganya tetap terbaru | HOOK — hook folder placement (AGENTS.md Rule 30). |
| `scripts/check/i18n-casing.ts` | jika `profile=full`, `i18n=yes`; sync menjaganya tetap terbaru | Title Case check for the words a button shows, in every locale (.claude/rules/web/ui-conventions.md § Copy). |
| `scripts/check/i18n.ts` | jika `profile=full`, `i18n=yes`; sync menjaganya tetap terbaru | Checks for: 1. |
| `scripts/check/no-reexport.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Refuses re-exports: a module may export only what it declares (AGENTS.md Rule 34). |
| `scripts/check/payload-vectors.json` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Vektor uji bersama yang wajib dibuka dan ditolak setiap implementasi envelope, termasuk kesepakatan kuncinya; tidak pernah dibuat ulang agar lolos |
| `scripts/check/responsive.ts` | jika `profile=full`, `responsive=yes`; sync menjaganya tetap terbaru | RESP — responsive layout. |
| `scripts/check/skeleton-pairs.ts` | jika `profile=full`, `skeletons=yes`; sync menjaganya tetap terbaru | Every loading skeleton a screen renders is measured against that screen, or named as not yet. |
| `scripts/check/skeleton-switch.sh` | jika `profile=full`, `skeletons=yes`; sync menjaganya tetap terbaru | IS_SKELETON_SHOWN and its twin IS_LOADER_SHOWN hold wired screens on their loading state, for comparing a placeholder with the real layout; IS_ERROR_SHOWN holds wired lists on their error state. |
| `scripts/check/soc.allow.json` | jika `profile=full`; sekali; lalu milik Anda | Pengecualian yang sudah di-review untuk pemeriksa separation of concerns |
| `scripts/check/soc.ts` | jika `profile=full`; sync menjaganya tetap terbaru | SOC — refuses logic in the presentation layer (AGENTS.md Rule 32). |
| `scripts/check/tailwind-classes.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Refuses a Tailwind class that is not in its canonical form (AGENTS.md Rule 33). |
| `scripts/generate/endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Writes the generated half of the endpoint registry from the OpenAPI spec and the exemptions in payload.config.json (.claude/PAYLOAD-CONTRACT.md § Registry). |
| `scripts/lib/openapi-endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | The payload contract's configuration, and the endpoint registry an OpenAPI document implies. |
| `scripts/lib/payload-agreement.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | The key-agreement half of the shared payload vectors, which scripts/check/crypto-interop.ts runs beside the AES vectors (.claude/PAYLOAD-CONTRACT.md § Tests and interop). |
| `scripts/lib/source-scan.ts` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Reading a source tree the way the payload checks need it: every TypeScript file, with comments and API prose blanked so a sentence that names a route is never read as code, and JSON compared by meaning rather than by formatting. |
| `scripts/lib/stylesheets.ts` | jika `profile=full`, `responsive=yes`; sync menjaganya tetap terbaru | Loading the stylesheets `scripts/check/responsive.ts` validates. |
| `scripts/measure/waterfall.ts` | jika `profile=full`; sync menjaganya tetap terbaru | `bun run measure:waterfall --path '/en/projects/42'`: one fresh load of a URL, with every API request and image it made, when each started and when it ended. |
| `scripts/next/env.ts` | jika `profile=full`; sync menjaganya tetap terbaru | Environment file bootstrap and preflight. |
| `src/components/ui/state-art.tsx` | jika `profile=full`, `state-views=yes`; sekali; lalu milik Anda | Tiga gambar garis awal untuk blok state: belum ada data, tanpa hasil, permintaan gagal |
| `src/components/ui/state-view.tsx` | jika `profile=full`, `state-views=yes`; sekali; lalu milik Anda | Blok yang ditampilkan halaman kosong, tanpa hasil, atau gagal: gambar, judul, langkah berikutnya, dan jalan keluar |
| `src/lib/api/endpoints/endpoints.generated.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Generated from `openapi.json` by `scripts/generate/endpoints.ts`. |
| `src/lib/api/endpoints/endpoints.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Every route this app calls, and what happens to its payload (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/aes-gcm.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The one cipher on the wire: AES-256-GCM through WebCrypto. |
| `src/lib/payload/base64url.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Bytes on the wire: base64url and UTF-8, the same way in the browser, on Node and on Bun. |
| `src/lib/payload/bridge.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The frontend server's crypto boundary, where the browser hop meets the backend hop. |
| `src/lib/payload/client.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The browser's half of the payload contract: one agreed key per tab, and the sealing and opening the API client's transport calls around each request (.claude/PAYLOAD-CONTRACT.md). |
| `src/lib/payload/codec.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | A JSON body into an envelope and back: the one place that decides the order of operations. |
| `src/lib/payload/ecdh.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Key agreement for the browser hop, where there is no secret the browser could hold. |
| `src/lib/payload/envelope.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The wire format: what an envelope is, and what its ciphertext is bound to. |
| `src/lib/payload/errors.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The closed set of ways an envelope can fail to become a payload. |
| `src/lib/payload/key-ring.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Pre-shared keys for server-to-server hops, which never reach a browser. |
| `src/lib/payload/mode.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The switch: whether this service enforces the payload contract. |
| `src/lib/payload/policy.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The endpoint registry's types, and the one place that decides what a policy seals. |
| `src/testing/components/ui/state-view.test.tsx` | jika `profile=full`, `state-views=yes`; sekali; lalu milik Anda | Unit tests for the state block: how each kind is announced, and what it draws and leaves out. |
| `src/testing/lib/api/endpoints/endpoints.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the endpoint registry: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/aes-gcm.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the AES-256-GCM layer: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/base64url.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for base64url and UTF-8 helpers: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/bridge.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the frontend server bridge between hops: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/client.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the browser transport calls: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/codec.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for sealing and opening JSON envelopes: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/ecdh.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for browser key agreement: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/envelope.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the envelope shape, freshness and AAD builders: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/errors.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the payload error codes: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/key-ring.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for pre-shared key rings: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/mode.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for the strict/off switch: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/policy.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for policies and the endpoint matcher: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `src/testing/lib/payload/vectors.test.ts` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Unit tests for this copy against the shared test vectors: part of the payload contract (.claude/PAYLOAD-CONTRACT.md). |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (13 baris) | `*.tsbuildinfo`, `.env`, `.env.*.local`, `.env.development`, `.env.local`, `.env.production`, `.env.test`, `.envrc`, `.next/`, `.serena/`, `coverage/`, `next-env.d.ts`, `node_modules/` |
| `package.json` | hanya script yang belum ada: format, format:check, lint, fl, fl:ci, type-check, test, test:coverage, env:init, env:check, check:dead-code, check:hooks, check:reexport, check:soc, check:tailwind, check:error-codes, check:error-catch, check:i18n, check:dialog-desc, check:responsive, check:skeleton-switch, measure:waterfall, check:skeleton-pairs, check:dockerfile, check:endpoints, check:crypto-interop, generate:endpoints | `scripts` |
| `tsconfig.json` | manual: draft menyebut `_kit/snippets/tsconfig.scripts.jsonc` | |
| `vitest.config.ts` | manual: draft menyebut `_kit/snippets/vitest.coverage.ts` | |

</details>

<details>
<summary><strong>agent-fe-nextjs-static</strong>: 62 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/agent-config.json` | jika `profile=full`, `i18n=yes`; sekali; lalu milik Anda | Pengaturan hook untuk stack ini, seperti generatedPaths atau migrationsDirs |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/bun-build-vs-bun-run-build.md` | jika `profile=full`; sync menjaganya tetap terbaru | `bun &lt;name&gt;` ≠ `bun run &lt;name&gt;` — build **and** test |
| `.claude/anti-patterns/export-keeps-building-without-headers-proxy-or-post.md` | jika `profile=full`; sync menjaganya tetap terbaru | A static export builds green without its headers, proxy or form endpoint |
| `.claude/anti-patterns/git-apply-check-passes-then-deletes.md` | jika `profile=full`; sync menjaganya tetap terbaru | `git apply --check` passes, then the patch deletes the files |
| `.claude/anti-patterns/hash-csp-goes-stale-on-every-build.md` | jika `profile=full`; sync menjaganya tetap terbaru | A hash-based CSP pasted once breaks the next build |
| `.claude/anti-patterns/in-memory-rate-limit-on-serverless.md` | jika `profile=full`; sync menjaganya tetap terbaru | A rate limit kept in memory does not limit a serverless endpoint |
| `.claude/anti-patterns/lightningcss-keeps-only-the-prefixed-backdrop-filter.md` | jika `profile=full`; sync menjaganya tetap terbaru | Writing both `backdrop-filter` forms can leave only the `-webkit-` one |
| `.claude/anti-patterns/nodejs-25-webstorage-ssr.md` | jika `profile=full`; sync menjaganya tetap terbaru | Node.js 25 — Broken localStorage breaks Next.js SSR |
| `.claude/anti-patterns/opengraph-image-has-no-extension-in-export.md` | jika `profile=full`; sync menjaganya tetap terbaru | A generated share image lands in `out/` without a file extension |
| `.claude/anti-patterns/page-opengraph-drops-the-site-share-image.md` | jika `profile=full`; sync menjaganya tetap terbaru | A page's own `openGraph` drops the site's share image |
| `.claude/anti-patterns/shared-git-index-across-sessions.md` | jika `profile=full`; sync menjaganya tetap terbaru | One checkout, several sessions, one `.git/index` |
| `.claude/anti-patterns/smooth-scroll-races-layout-shift.md` | jika `profile=full`; sync menjaganya tetap terbaru | A smooth scroll started before a layout-shifting state change gets visually undone |
| `.claude/anti-patterns/unlayered-css-beats-tailwind-layers.md` | jika `profile=full`; sync menjaganya tetap terbaru | One unlayered rule beats every Tailwind utility |
| `.claude/docs/lint-config.md` | jika `profile=full`; sync menjaganya tetap terbaru | Why the lint and format configs say what they say |
| `.claude/rules/typescript/conventions.md` | jika `profile=full`; sync menjaganya tetap terbaru | TypeScript conventions for a static site |
| `.claude/rules/web/analytics-consent.md` | jika `profile=full`; sync menjaganya tetap terbaru | Analytics and consent |
| `.claude/rules/web/design-quality.md` | jika `profile=full`; sync menjaganya tetap terbaru | Design quality for a marketing site |
| `.claude/rules/web/forms-on-static-hosting.md` | jika `profile=full`; sync menjaganya tetap terbaru | Forms on a static site |
| `.claude/rules/web/heavy-hero.md` | jika `profile=full`; sync menjaganya tetap terbaru | A heavy hero without a slow page |
| `.claude/rules/web/i18n.md` | jika `profile=full`, `i18n=yes`; sync menjaganya tetap terbaru | Languages on a static site (next-intl) |
| `.claude/rules/web/no-app-machinery.md` | jika `profile=full`; sync menjaganya tetap terbaru | No app machinery on a static site |
| `.claude/rules/web/performance.md` | jika `profile=full`; sync menjaganya tetap terbaru | Performance: Core Web Vitals and budgets |
| `.claude/rules/web/responsive.md` | jika `profile=full`; sync menjaganya tetap terbaru | Responsive layout |
| `.claude/rules/web/security.md` | jika `profile=full`; sync menjaganya tetap terbaru | Security for a static site |
| `.claude/rules/web/seo.md` | jika `profile=full`; sync menjaganya tetap terbaru | Search and sharing metadata |
| `.claude/rules/web/static-export.md` | jika `profile=full`; sync menjaganya tetap terbaru | Keep the site static |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.env.example` | jika `profile=full`; sekali; lalu milik Anda | Copy to .env.local for local builds, and set the same names in the host's build environment. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-fe-nextjs-static:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yaml` | jika `profile=full`, `ci-gate=yes`; sync menjaganya tetap terbaru | The pull-request quality gate for this static site, installed by /agent-fe-nextjs-static:setup. |
| `.github/workflows/react-doctor.yml` | jika `profile=full`, `react-doctor=yes`; sync menjaganya tetap terbaru | React Doctor: security, performance, correctness, accessibility and architecture findings for the site's React code, as review comments on the changed lines, one summary comment and a commit status. |
| `.husky/pre-commit` | jika `profile=full`; sync menjaganya tetap terbaru | Menjalankan gate pada file yang di-stage sebelum setiap commit |
| `.oxfmtrc.json` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan formatter oxfmt |
| `AGENTS.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | AGENTS.md — &lt;Site Name&gt; |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | &lt;Site Name&gt; — Claude Code Config |
| `SSOT.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | SSOT.md — &lt;Site Name&gt; |
| `doctor.config.json` | jika `profile=full`, `react-doctor=yes`; sync menjaganya tetap terbaru | Pengaturan React Doctor (dead code diserahkan ke knip) |
| `knip.json` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan dead code untuk knip |
| `lighthouserc.json` | jika `profile=full`, `lighthouse=yes`; sekali; lalu milik Anda | Anggaran Lighthouse CI: LCP, CLS, dan TBT |
| `oxlint.json` | jika `profile=full`; sekali; lalu milik Anda | Aturan lint oxlint; alasannya ada di .claude/docs/lint-config.md |
| `public/_headers` | jika `profile=full`, `headers=yes`; sekali; lalu milik Anda | Response headers for every page, in the _headers format several static hosts read: a path pattern line, then indented "Name: value" lines. |
| `scripts/check/a11y.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Accessibility of the built pages in a real browser. |
| `scripts/check/broken-links.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Internal links and assets of the built pages resolve: every same-site href/src/srcset (links, images, scripts, stylesheets, icons, media) names a file in the build, and every #fragment names an id on its target page. |
| `scripts/check/bundle-budget.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | First-load weight of every built page: the JavaScript it runs (same-site &lt;script src&gt; files plus inline scripts) and the CSS it loads (stylesheets plus inline &lt;style&gt;), gzipped at level 6 the way most hosts send them. |
| `scripts/check/font-budget.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Font budget: at most fonts.maxFamilies families (default 2), self-hosted (no third-party font requests), with the file count, total size, static weights and formats kept in check. |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates: `bash scripts/check/gates.sh` runs them, and so does .husky/pre-commit. |
| `scripts/check/image-budget.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Images and other public/ assets. |
| `scripts/check/jsonld.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Structured data in the built pages: every &lt;script type="application/ld+json"&gt; parses as JSON, names schema.org as its @context, gives every node a @type, carries the minimum properties this kit asks of common types, and uses absolute URLs. |
| `scripts/check/lib/site.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Shared helpers for the static-site checks in scripts/check/ (installed by agent-fe-nextjs-static). |
| `scripts/check/metadata.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Per-route metadata of the built pages: &lt;html lang&gt;, viewport, a unique title and description, an absolute self-canonical on the production origin, and reciprocal hreflang alternates with x-default. |
| `scripts/check/og-image.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Share cards of the built pages: every indexable page has og:title and an og:image that is an absolute URL on the production origin, exists in the build, is PNG/JPEG/GIF/WebP, is at least the configured size (1200x630 by default) and under the byte budget, and matches any declared og:image:width/height. |
| `scripts/check/security-headers.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Security headers for static hosting. |
| `scripts/check/serve.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Serves the built site on 127.0.0.1 the way a static host would, for the checks that need a browser: a11y.mjs, and Lighthouse CI through lighthouserc.json. |
| `scripts/check/site-audit.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Runs every static-site check against the built site and prints one table: the post-build gate (CI after `next build`, /agent-fe-nextjs-static:seo-audit and :launch-checklist). |
| `scripts/check/site.config.json` | jika `profile=full`; sekali; lalu milik Anda | URL situs, mode, dan anggaran yang dibaca pemeriksa situs |
| `scripts/check/sitemap-robots.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | robots.txt and the sitemap of the built site. |
| `scripts/check/static-export.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Keeps a static site static, from the source (no build needed; fast enough for pre-commit). |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (5 baris) | `.next/`, `out/`, `node_modules/`, `*.tsbuildinfo`, `.lighthouseci/` |
| `package.json` | hanya script yang belum ada: format, format:check, lint, fl:ci, type-check, check:dead-code, check:static, check:site, check:bundle, check:a11y, check:lighthouse, serve:build | `scripts` |

</details>

<details>
<summary><strong>agent-fe-threejs</strong>: 8 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/rules/web/3d.md` | selalu; sync menjaganya tetap terbaru | 3D scenes: three.js and React Three Fiber |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `docs/3d-skills.md` | selalu; sync menjaganya tetap terbaru | 3D skills, installed by reference |
| `scripts/check/3d-budget.json` | sekali; lalu milik Anda | Batas model, segitiga, dan tekstur, dengan pengecualian beralasan |
| `scripts/check/3d-budget.mjs` | selalu; sync menjaganya tetap terbaru | 3D-BUDGET — asset budgets for a site that ships three.js or React Three Fiber scenes. |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.claude/settings.json` | manual: draft menyebut `_kit/snippets/skill-overrides.json` | |
| `scripts/check/gates.list` | manual: draft menyebut `_kit/snippets/gates.list` | |

</details>

<details>
<summary><strong>agent-ios-swiftui</strong>: 98 berkas</summary>

| Berkas | Kapan setup memasangnya | Isinya (judul berkasnya) |
| --- | --- | --- |
| `.claude/ANALYTICS.example.md` | jika `profile=full`, `analytics=yes`; sekali; lalu milik Anda | Analytics: Read API Access |
| `.claude/PAYLOAD-CONTRACT.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract: Sealed Bodies and One Endpoint Registry |
| `.claude/SERENA-WORKSPACE.example.md` | jika `profile=full`, `serena-workspace=yes`; sekali; lalu milik Anda | Serena: Shared Multi-Repo Workspace Scoping |
| `.claude/agent-config.json` | jika `profile=lite` / `profile=full`; sekali; lalu milik Anda | Pengaturan hook untuk stack ini, seperti generatedPaths atau migrationsDirs |
| `.claude/anti-patterns/INDEX.md` | jika `profile=full`; sekali; lalu milik Anda | Anti-Patterns Index |
| `.claude/anti-patterns/closed-openapi-enum-throws-on-new-code.md` | jika `profile=full`; sync menjaganya tetap terbaru | A closed OpenAPI enum turns a new error code into a decoding failure |
| `.claude/anti-patterns/file-length-counts-comments-by-default.md` | jika `profile=full`; sync menjaganya tetap terbaru | `file_length` counts blank and comment lines unless told not to |
| `.claude/anti-patterns/formatted-ignores-environment-locale.md` | jika `profile=full`; sync menjaganya tetap terbaru | `value.formatted()` and `String(format:)` ignore the screen's locale |
| `.claude/anti-patterns/full-accessibility-audit-outlasts-hosted-runner.md` | jika `profile=full`; sync menjaganya tetap terbaru | A full accessibility audit outlasts a hosted macOS runner |
| `.claude/anti-patterns/macos-latest-is-a-different-xcode.md` | jika `profile=full`; sync menjaganya tetap terbaru | `macos-latest` builds with a different Xcode than yours |
| `.claude/anti-patterns/nested-swiftlint-config-replaces-root.md` | jika `profile=full`; sync menjaganya tetap terbaru | A nested `.swiftlint.yml` silently replaces the root rules for its folder |
| `.claude/anti-patterns/package-text-reads-main-bundle.md` | jika `profile=full`; sync menjaganya tetap terbaru | Text inside a Swift package reads the app's catalog |
| `.claude/anti-patterns/periphery-reads-a-stale-index.md` | jika `profile=full`; sync menjaganya tetap terbaru | Periphery reads a stale index on a developer's Mac |
| `.claude/anti-patterns/preconcurrency-warnings-escape-werror.md` | jika `profile=full`; sync menjaganya tetap terbaru | Some concurrency warnings stay warnings with warnings as errors |
| `.claude/anti-patterns/state-macro-changes-init-semantics.md` | jika `profile=full`; sync menjaganya tetap terbaru | `@State` builds its initial value once with Xcode 27, on every view init before |
| `.claude/anti-patterns/string-literal-in-ternary-is-not-extracted.md` | jika `profile=full`; sync menjaganya tetap terbaru | A string literal in a ternary or a tuple is not extracted |
| `.claude/anti-patterns/swiftlint-analyze-sees-zero-files.md` | jika `profile=full`; sync menjaganya tetap terbaru | `swiftlint analyze` passes because it analyzed nothing |
| `.claude/anti-patterns/text-string-is-never-localized.md` | jika `profile=full`; sync menjaganya tetap terbaru | `Text(someString)` is never localized |
| `.claude/anti-patterns/xccov-omits-package-files.md` | jika `profile=full`; sync menjaganya tetap terbaru | Xcode's coverage report leaves Swift package files out |
| `.claude/anti-patterns/xcodebuild-never-syncs-string-catalog.md` | jika `profile=full`; sync menjaganya tetap terbaru | `xcodebuild` never updates the String Catalog |
| `.claude/mcp/xcode.example.json` | jika `profile=full`; sync menjaganya tetap terbaru | Jembatan MCP Xcode (xcrun mcpbridge), dimuat untuk satu sesi dengan --mcp-config selagi Xcode terbuka |
| `.claude/rules/common/error-codes.md` | jika `profile=full`; sync menjaganya tetap terbaru | Error codes: the app side of the API contract |
| `.claude/rules/common/payload-contract.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Payload Contract (short form) |
| `.claude/rules/ios/packages.md` | jika `profile=full`; sync menjaganya tetap terbaru | The logic package: Domain, APIClient, Features |
| `.claude/rules/ios/payload.md` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Sealed bodies: the app's half of the payload contract |
| `.claude/rules/ios/strings.md` | jika `profile=full`; sync menjaganya tetap terbaru | Text, String Catalogs and locale |
| `.claude/rules/ios/swiftui.md` | jika `profile=full`; sync menjaganya tetap terbaru | The app target: composition root and views |
| `.claude/rules/ios/testing.md` | jika `profile=full`; sync menjaganya tetap terbaru | Tests |
| `.claude/rules/swift/coverage.md` | jika `profile=full`; sync menjaganya tetap terbaru | Coverage of the Swift logic package |
| `.claude/settings.json` | digabung ke milik Anda (hanya menambah; nilai Anda yang menang) | Izin (allow, ask, deny) dan, dari agent-core, sandbox Bash |
| `.env.ci.example` | jika `profile=full`; sekali; lalu milik Anda | The dummy variables the unit tests need in CI, as KEY=VALUE lines; never a real secret. |
| `.githooks/pre-commit` | jika `profile=full`; sekali; lalu milik Anda | The pre-commit gate: the lines of scripts/check/gates.list the staged files need. |
| `.github/CODEOWNERS` | jika `profile=full`; sekali; lalu milik Anda | Code owners: GitHub asks them to review every pull request that touches a matching path. |
| `.github/PULL_REQUEST_TEMPLATE/dev.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk pekerjaan yang masuk ke dev |
| `.github/PULL_REQUEST_TEMPLATE/promotion.md` | jika `profile=full`, `pr-templates=yes`; sekali; lalu milik Anda | Template pull request untuk promosi dev ke prod |
| `.github/workflows/deepseek-review.yml` | jika `profile=full`, `deepseek-review=yes`; sync menjaganya tetap terbaru | An AI review of each pull request by DeepSeek, installed by /agent-ios-swiftui:setup when you answer deepseek-review=yes. |
| `.github/workflows/quality-gate.yml` | jika `profile=full`, `ci-gate=yes`; sync menjaganya tetap terbaru | The pull-request quality gate for this iOS app, installed by /agent-ios-swiftui:setup. |
| `.periphery.yml` | jika `profile=full`; sekali; lalu milik Anda | Periphery's settings for the dead-code check (AGENTS.md Rule 27). |
| `.swift-format` | jika `profile=full`; sekali; lalu milik Anda | Pengaturan swift-format: indentasi 4 spasi, baris 120 karakter |
| `.swift-format-ignore` | jika `profile=full`; sekali; lalu milik Anda | Paths swift-format leaves alone, in .gitignore syntax (Xcode's swift-format reads this file). |
| `.swiftlint.yml` | jika `profile=full`; sekali; lalu milik Anda | SwiftLint for this app (agent-ios-swiftui; AGENTS.md cites each rule by number). |
| `AGENTS.md` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | AGENTS.md: &lt;Project Name&gt; iOS app |
| `App/PrivacyInfo.xcprivacy` | jika `profile=full`; sekali; lalu milik Anda | Privacy manifest app: data yang dikumpulkan dan alasan untuk setiap required-reason API |
| `CLAUDE.md` | starter-nya, jika repo belum punya CLAUDE.md | &lt;Project Name&gt; |
| `Config/Base.xcconfig` | jika `profile=full`; sekali; lalu milik Anda | Build settings every target of the app project shares (AGENTS.md Rules 19, 20 and 28). |
| `Config/Debug.xcconfig` | jika `profile=full`; sekali; lalu milik Anda | The Debug configuration: Base.xcconfig plus what a debug build needs. |
| `Config/Release.xcconfig` | jika `profile=full`; sekali; lalu milik Anda | The Release configuration: Base.xcconfig plus what a shipped build needs. |
| `Packages/AppCore/Package.swift` | jika `profile=full`; sekali, jika belum ada; lalu milik Anda | swift-tools-version: 6.2 The app's logic, tested by `swift test` on the Mac without a simulator (AGENTS.md Rules 1, 2, 21 and 22; .claude/rules/ios/packages.md). |
| `Packages/AppCore/Sources/APIClient/AppProblem.swift` | jika `profile=full`; sekali; lalu milik Anda | A problem detail (RFC 9457) as this app reads it. |
| `Packages/AppCore/Sources/APIClient/PayloadBase64URL.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Bytes as an envelope and the x-payload-epk header carry them: unpadded base64url, the encoding every implementation of the payload contract writes (.claude/PAYLOAD-CONTRACT.md § Wire format). |
| `Packages/AppCore/Sources/APIClient/PayloadCipher.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The one cipher on the wire: AES-256-GCM through CryptoKit, a 12-byte nonce fresh for every seal and the 16-byte tag appended to the ciphertext (.claude/PAYLOAD-CONTRACT.md § Wire format). |
| `Packages/AppCore/Sources/APIClient/PayloadCodec.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | A JSON body into an envelope and back: the one place that decides the order of operations. |
| `Packages/AppCore/Sources/APIClient/PayloadEnvelope.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The wire format of the payload contract: what an envelope is, and what its ciphertext is bound to. |
| `Packages/AppCore/Sources/APIClient/PayloadError.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The closed set of ways a sealed exchange fails, as this app sees it (.claude/PAYLOAD-CONTRACT.md § Refusals and error codes). |
| `Packages/AppCore/Sources/APIClient/PayloadKeyAgreement.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Key agreement for this app's hop. |
| `Packages/AppCore/Sources/APIClient/PayloadMiddleware.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The only place this app seals and opens bodies (AGENTS.md Rules 29 and 30): a middleware of the generated client, last in its list so it runs innermost, next to the transport. |
| `Packages/AppCore/Sources/APIClient/PayloadProblem.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The one error mapper of the APIClient's calls (AGENTS.md Rules 12 and 32): whatever a call of the generated client throws reaches the screens as an AppProblem, and a payload failure as the problem of its ENVELOPE_* code, the same one a refusal from the server names. |
| `Packages/AppCore/Sources/APIClient/PayloadRegistry.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The registry's types: every operation of the generated client is one entry with its pattern and its policy, keyed by the operation ID the client passes to its middlewares (AGENTS.md Rule 29). |
| `Packages/AppCore/Sources/APIClient/PayloadSession.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | This app's half of the payload handshake (.claude/PAYLOAD-CONTRACT.md § Hops): one key agreed per session from `GET` on the registry's handshake, held in memory only and never in the Keychain, and never pinned: the server may rotate its key pair, and an installed app follows by agreeing again (AGENTS.md Rule 31). |
| `Packages/AppCore/Sources/APIClient/openapi-generator-config.yaml` | jika `profile=full`; sekali; lalu milik Anda | swift-openapi-generator's settings for the APIClient target. |
| `Packages/AppCore/Tests/APIClientTests/AppProblemTests.swift` | jika `profile=full`; sekali; lalu milik Anda | AppProblem through its public surface: decoding, the code it resolves, and what a screen shows. |
| `Packages/AppCore/Tests/APIClientTests/PayloadBase64URLTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadBase64URL: unpadded base64url out, and the lenient reading the other implementations share. |
| `Packages/AppCore/Tests/APIClientTests/PayloadCipherTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadCipher: a fresh nonce per seal, the tag appended, and one refusal for every way opening fails. |
| `Packages/AppCore/Tests/APIClientTests/PayloadCodecTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadCodec: JSON in, an envelope out, and the order in which opening refuses. |
| `Packages/AppCore/Tests/APIClientTests/PayloadEnvelopeTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadEnvelope: the shape it reads and writes, the AAD it binds, and the freshness window. |
| `Packages/AppCore/Tests/APIClientTests/PayloadErrorTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadCode and PayloadError: the five wire codes, and the one that drops the agreed key. |
| `Packages/AppCore/Tests/APIClientTests/PayloadKeyAgreementTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadKeyAgreement beyond the shared vectors: the labels it uses, and keys that are no points. |
| `Packages/AppCore/Tests/APIClientTests/PayloadMiddlewareResponseTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadMiddleware's answers against the fake server: what it opens, which plaintext it accepts, the refusals it throws, and when the session agrees a new key. |
| `Packages/AppCore/Tests/APIClientTests/PayloadMiddlewareTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadMiddleware's requests against the fake server: which operations it seals, which it lets pass, and the envelope a server opens. |
| `Packages/AppCore/Tests/APIClientTests/PayloadProblemTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | AppProblem(failure:), the one error mapper: what a screen gets for whatever a call threw. |
| `Packages/AppCore/Tests/APIClientTests/PayloadRegistryTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadRegistry: what each policy seals, and the generated registry's shape. |
| `Packages/AppCore/Tests/APIClientTests/PayloadSessionTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | PayloadSession against a handshake at the transport boundary: one handshake per session, a failed one forgotten, the answers it refuses, and `off` honoured only where a build allows it. |
| `Packages/AppCore/Tests/APIClientTests/PayloadTestServer.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The server's half of the payload contract, faked at the transport boundary for the session and middleware tests: its own P-256 key pair, the handshake, and the opening and sealing a backend does. |
| `Packages/AppCore/Tests/APIClientTests/PayloadVectorFile.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | scripts/check/payload-vectors.json as PayloadVectorsTests reads it: the shapes of its sections, and JSON compared by meaning. |
| `Packages/AppCore/Tests/APIClientTests/PayloadVectorsTests.swift` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | The shared vectors (AGENTS.md Rule 33): scripts/check/payload-vectors.json is the same file in every repo that speaks the payload contract, and this cipher, its AAD and its key agreement must agree with it byte for byte. |
| `payload.config.json` | jika `profile=full`, `payload-encryption=yes`; sekali; lalu milik Anda | Sakelar kontrak payload (strict, di-commit), pengecualian rute beserta alasannya, dan repo peer yang ikut diperiksa |
| `scripts/check/ci-env.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Runs a command with the environment CI's unit tests get, and nothing else: PATH, HOME, TMPDIR, the locale, CI=true and CI's test variables. |
| `scripts/check/coverage-exempt.txt` | jika `profile=full`; sekali; lalu milik Anda | Files the coverage report leaves out (AGENTS.md Rule 22; .claude/rules/swift/coverage.md). |
| `scripts/check/coverage-per-file.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Coverage per file: every measured file at 100%, in the metrics its toolchain reports. |
| `scripts/check/coverage-policy.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | COVER: refuses a coverage gate that was weakened. |
| `scripts/check/coverage.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Coverage of the logic packages, file by file (AGENTS.md Rule 22; .claude/rules/swift/coverage.md). |
| `scripts/check/error-codes.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The app's error codes agree with the backend's spec (AGENTS.md Rule 12; .claude/rules/common/error-codes.md). |
| `scripts/check/gates.list` | jika `profile=full`; sekali; lalu milik Anda | This repo's gates. |
| `scripts/check/i18n-catalog.json` | jika `profile=full`, `locales=en,id`; sekali; lalu milik Anda | Locale yang wajib dimiliki setiap key String Catalog, dibaca i18n-catalog.mjs |
| `scripts/check/i18n-catalog.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | The String Catalog gate, the iOS side of the kit's check:i18n (AGENTS.md Rules 6 and 7; .claude/rules/ios/strings.md). |
| `scripts/check/lint-suppressions.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Every suppression says why, and the ones nothing can prove stale are not allowed at all (AGENTS.md Rule 17). |
| `scripts/check/package-graph.json` | jika `profile=full`; sekali; lalu milik Anda | Lapisan paket logika dan plugin build-tool yang diizinkan, dibaca package-graph.sh |
| `scripts/check/package-graph.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The logic packages keep the shape the rules describe (AGENTS.md Rules 1, 2, 21 and 22; .claude/rules/ios/packages.md). |
| `scripts/check/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | The static half of the payload contract for the Go, Rust and Swift stacks (.claude/PAYLOAD-CONTRACT.md). |
| `scripts/check/payload-vectors.json` | jika `profile=full`, `payload-encryption=yes`; sync menjaganya tetap terbaru | Vektor uji bersama yang wajib dibuka dan ditolak setiap implementasi envelope, termasuk kesepakatan kuncinya; tidak pernah dibuat ulang agar lolos |
| `scripts/check/privacy-manifest.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The privacy manifest names a reason for every required-reason API the app's code uses (AGENTS.md Rule 25). |
| `scripts/check/xcode-settings.sh` | jika `profile=full`; sync menjaganya tetap terbaru | The Xcode project's build settings live in Config/*.xcconfig, and say what the rules need (AGENTS.md Rules 19, 20 and 28; .claude/rules/ios/swiftui.md). |
| `scripts/generate/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | Writes the payload registry from the OpenAPI document and payload.config.json. |
| `scripts/ios/api-client.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Regenerates the API client from the backend's spec copy (AGENTS.md Rule 11). |
| `scripts/ios/app.sh` | jika `profile=full`; sync menjaganya tetap terbaru | Builds and tests the app target for the simulator, and never signs (CODE_SIGNING_ALLOWED=NO). |
| `scripts/lib/payload-registry.mjs` | jika `profile=full`; sync menjaganya tetap terbaru | The payload registry's shared half for the Go, Rust and Swift stacks. |
| `CLAUDE.md` | satu blok terkelola, ditambahkan di akhir | `## Agent config kit` |
| `.gitignore` | satu blok terkelola (12 baris) | `.serena/`, `.skillspector/`, `.env`, `.env.*`, `!.env.example`, `!.env.*.example`, `.build/`, `.swiftpm/`, `/coverage`, `DerivedData/`, `xcuserdata/`, `*.xcresult` |

</details>
<!-- files:end -->

<details>
<summary><strong>Katalog lengkap hasil generator (setiap hook, perintah, agen, skill, dan workflow)</strong></summary>

<!-- catalog:start -->
<!-- Generated by scripts/catalog.mjs from the plugin manifests, docs/ and docs/catalog.json. Edit those, then run it. -->

### agent-core

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `session-start` | Hook (SessionStart) | Membuat zsh milik Claude berperilaku seperti bash untuk glob, `=word`, dan pemisahan kata | Berjalan sendiri saat sesi dimulai | Lebih sedikit kegagalan shell yang membingungkan | [session-start](docs/agent-core/session-start.md) |
| `prompt-intent` | Hook (UserPromptSubmit) | Mengarahkan singkatan `/debug` ke debugging yang dimulai dari reproduksi, dan membersihkan state hook yang lama | Ketik `/debug <gejala>` | Debugging dimulai dari reproduksi, bukan tebakan | [prompt-intent](docs/agent-core/prompt-intent.md) |
| `safety-check` | Hook (PreToolUse pada `Bash`) | Menolak perintah shell yang merusak atau tak bisa dibatalkan, push ke branch yang dilindungi, melewati gate, dan setiap pembacaan shell atas file `.env*` asli | Berjalan sendiri sebelum setiap panggilan `Bash` | Perintah yang akan Anda sesali tidak pernah berjalan | [safety-check](docs/agent-core/safety-check.md) |
| `db-guard` | Hook (PreToolUse pada `mcp__.*`) | Meloloskan satu pernyataan SQL baca-saja; menahan penulisan sampai Anda membuka `db` | Berjalan sendiri sebelum tool SQL produksi | Tidak ada `DELETE` mendadak di produksi | [db-guard](docs/agent-core/db-guard.md) |
| `mcp-guard` | Hook (PreToolUse pada penulisan lewat GitHub MCP) | Menolak penulisan MCP GitHub ke branch yang dilindungi | Berjalan sendiri sebelum empat tool MCP GitHub yang menulis | Menutup jalan memutar di luar guard shell | [mcp-guard](docs/agent-core/mcp-guard.md) |
| `post-commit` | Hook (PostToolUse pada `Bash`) | Menunjukkan apa yang benar-benar dibawa sebuah commit | Berjalan sendiri setelah commit | Perubahan staged milik sesi lain tidak bisa ikut diam-diam | [post-commit](docs/agent-core/post-commit.md) |
| `post-edit` | Hook (PostToolUse pada edit berkas) | Memformat lalu me-lint setiap file yang ditulis, dengan tool proyek Anda sendiri | Berjalan sendiri setelah setiap penulisan file | Temuan diperbaiki di edit berikutnya, bukan saat commit | [post-edit](docs/agent-core/post-edit.md) |
| `/agent-core:branch-cleanup` | Perintah (Anda yang memulai) | Menghapus branch yang sudah di-merge setelah Anda mengonfirmasi daftarnya | `/agent-core:branch-cleanup` | Remote rapi, tidak ada yang belum di-merge yang hilang | [branch-cleanup](docs/agent-core/branch-cleanup.md) |
| `/agent-core:check-fix` | Perintah | Menjalankan gate kualitas, memperbaiki tiap kegagalan pada penyebabnya, lalu mengulang sampai semuanya lolos | `/agent-core:check-fix` saat ada gate yang merah | Gate hijau tanpa temuan yang dibungkam | [check-fix](docs/agent-core/check-fix.md) |
| `/agent-core:checkpoint-summary` | Perintah | Ringkasan serah terima sesi: yang selesai, yang tertunda, dan langkah berikutnya | `/agent-core:checkpoint-summary` | Sesi berikutnya mulai dari titik akhir sesi ini | [checkpoint-summary](docs/agent-core/checkpoint-summary.md) |
| `/agent-core:checkpoint` | Perintah (Anda yang memulai) | Commit pengaman lokal untuk file sesi ini; tidak pernah push | `/agent-core:checkpoint before refactor` | Jalan pulang yang murah | [checkpoint](docs/agent-core/checkpoint.md) |
| `/agent-core:commit` | Perintah (Anda yang memulai) | Menjalankan gate dan menyusun pesan commit; Anda sendiri yang commit | `/agent-core:commit` | Gate yang merah tidak pernah jadi commit | [commit](docs/agent-core/commit.md) |
| `/agent-core:create-pr` | Perintah (Anda yang memulai) | Menyusun PR dari template Anda, meminta konfirmasi, lalu push dan membukanya | `/agent-core:create-pr` | PR konsisten, tidak pernah push ke `main` | [create-pr](docs/agent-core/create-pr.md) |
| `/agent-core:help` | Perintah | Memberi tahu perintah berikutnya dan mendaftar semua perintah kit | `/agent-core:help` | Tidak perlu menghafal perintah | [help](docs/agent-core/help.md) |
| `/agent-core:learn-session` | Perintah | Menulis pelajaran sesi ke aturan, pemeriksa, referensi, atau anti-pattern | `/agent-core:learn-session` | Jebakan yang sama tidak terulang | [learn-session](docs/agent-core/learn-session.md) |
| `/agent-core:merge-pr` | Perintah (Anda yang memulai) | Memeriksa kesiapan PR, lalu merge dengan merge commit setelah Anda konfirmasi | `/agent-core:merge-pr 42` | Pemeriksaan yang dilewati dan thread terbuka ketahuan | [merge-pr](docs/agent-core/merge-pr.md) |
| `/agent-core:plan` | Perintah | Menulis rencana sebelum kode dan menunggu persetujuan Anda | `/agent-core:plan add password reset` | Cakupan dan risiko disepakati sebelum kerja dimulai | [plan](docs/agent-core/plan.md) |
| `/agent-core:promote` | Perintah (Anda yang memulai) | PR ke `dev`, promosi ke `prod`, audit env dan migrasi, lalu verifikasi deploy berdasarkan waktu | `/agent-core:promote` | "Sudah di-merge" tidak tertukar dengan "sudah live" | [promote](docs/agent-core/promote.md) |
| `/agent-core:rca` | Perintah | Reproduksi, temukan baris penyebabnya, perbaiki dengan tes yang gagal tanpa perbaikannya | `/agent-core:rca checkout returns 500` | Perbaikan yang tidak kambuh | [rca](docs/agent-core/rca.md) |
| `/agent-core:resolve-pr-review` | Perintah (Anda yang memulai) | Memilah komentar review terhadap aturan Anda, menerapkan yang Anda terima, dan menjawab tiap thread | `/agent-core:resolve-pr-review 42` | Saran bot yang melanggar aturan Anda ditolak beserta alasannya | [resolve-pr-review](docs/agent-core/resolve-pr-review.md) |
| `/agent-core:review` | Perintah | Me-review perubahan staged atau branch pada dua sumbu di subagent terpisah: standar repo (reviewer stack) dan spesifikasi yang diimplementasikan, dilaporkan terpisah | `/agent-core:review` | Aturan stack dan spesifikasi masing-masing diperiksa baris demi baris, tanpa laporan yang satu menenggelamkan yang lain | [review](docs/agent-core/review.md) |
| `/agent-core:setup` | Perintah (Anda yang memulai) | Memasang izin, aturan, skrip pemeriksa, serta helper unlock dan `.env` milik agent-core setelah dry run yang Anda setujui | `/agent-core:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-core/setup.md) |
| `/agent-core:ship` | Perintah (Anda yang memulai) | Review, perbaiki setiap temuan Medium ke atas, commit, dan push sekali jalan | `/agent-core:ship` | Pekerjaan yang selesai meninggalkan mesin dalam keadaan sudah di-review | [ship](docs/agent-core/ship.md) |
| `/agent-core:sync` | Perintah (Anda yang memulai) | Membandingkan repo dengan yang dipasang setup; `--check` melaporkan pergeseran, selain itu menulis setelah draft | `/agent-core:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-core/sync.md) |
| `agent-core:reviewer` | Agen | Memeriksa diff terhadap `AGENTS.md` dan `.claude/rules/` | Lewat `/agent-core:review` jika tidak ada reviewer stack | Temuan yang mengutip aturan, di stack apa pun | [reviewer](docs/agent-core/reviewer.md) |
| `agent-core:security-guard` | Agen | Rahasia, injeksi, otorisasi, dan perubahan pada pagar pengaman agen | Lewat `/agent-core:review`, atau minta langsung | Kemunduran keamanan ditandai sebelum commit | [security-guard](docs/agent-core/security-guard.md) |
| `agent-core:spec-reviewer` | Agen | Memeriksa diff terhadap spesifikasi yang diimplementasikannya (issue, rencana yang disetujui, atau file spesifikasi), setiap temuan mengutip baris spesifikasinya | Lewat `/agent-core:review`, sebagai sumbu spesifikasi | Perubahan yang lolos semua aturan tetapi meleset dari yang diminta tertangkap sebelum merge | [spec-reviewer](docs/agent-core/spec-reviewer.md) |
| `.github/workflows/codeql.yml` | Workflow | Pemindaian kode CodeQL di setiap pull request, untuk bahasa yang ada di repo | Berjalan sendiri di setiap pull request | Pemindaian kode tanpa jadwal mingguan | [codeql](docs/agent-core/codeql.md) |
| `.github/workflows/dependency-review.yml` | Workflow | Menggagalkan pull request yang menambah dependensi dengan kerentanan tinggi atau kritis | Berjalan sendiri di setiap pull request | Dependensi rentan dihentikan saat ditambahkan, tanpa Dependabot | [dependency-review](docs/agent-core/dependency-review.md) |
| `.github/workflows/workflows-lint.yml` | Workflow | actionlint, zizmor, dan pinact atas file GitHub Actions saat pull request mengubahnya | Berjalan saat pull request menyentuh `.github/` atau `actions/` | Action yang tidak di-pin dan workflow yang bisa diinjeksi tidak pernah masuk | [workflows-lint](docs/agent-core/workflows-lint.md) |

### agent-ai-fastapi

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `migration-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit tangan pada revisi Alembic hasil generator | Berjalan sendiri sebelum penulisan file | Database, log migrasi, dan skema tetap selaras | [migration-guard](docs/agent-ai-fastapi/migration-guard.md) |
| `/agent-ai-fastapi:setup` | Perintah (Anda yang memulai) | Memasang aturan backend dan Python, anti-pattern, konfigurasi pre-commit dan gate, contoh pipeline, dan CI pull request untuk repo FastAPI + uv setelah dry run yang Anda setujui | `/agent-ai-fastapi:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-ai-fastapi/setup.md) |
| `/agent-ai-fastapi:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-ai-fastapi (`--check`), atau memperbaruinya setelah dry run | `/agent-ai-fastapi:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-ai-fastapi/sync.md) |
| `agent-ai-fastapi:ai-reviewer` | Agen | Indireksi penyedia, streaming, problem+json, dan tipe dalam layanan FastAPI + LLM | Lewat `/agent-core:review` | Kesalahan layanan LLM yang tidak terlihat oleh gate | [ai-reviewer](docs/agent-ai-fastapi/ai-reviewer.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Review AI dari DeepSeek atas diff pull request, sebagai satu komentar yang diperbarui; tanpa checkout | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk mengulang | Pembaca kedua di setiap pull request dengan biaya satu atau dua sen | [deepseek-review](docs/agent-ai-fastapi/deepseek-review.md) |
| `.github/workflows/quality-gate.yml` | Workflow (opsional) | Pemanggil quality gate reusable milik kit untuk stack ini, di-pin ke satu commit | Jawab `ci-gate=yes` (disarankan); berjalan di setiap pull request | Setiap pull request menjalankan gate yang sama dengan hook pre-commit, dan lebih | [quality-gate](docs/agent-ai-fastapi/quality-gate.md) |

### agent-be-axum

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `migration-guard` | Hook (PreToolUse pada edit berkas) | Menjaga migrasi sqlx tulisan tangan tetap append-only setelah masuk branch terlindungi | Berjalan sendiri sebelum penulisan file | Migrasi yang mungkin sudah dijalankan database tidak pernah berubah | [migration-guard](docs/agent-be-axum/migration-guard.md) |
| `generated-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit tangan pada output generator: cache query sqlx dan openapi.json | Berjalan sendiri sebelum penulisan file | Cache query dan spec hanya berubah lewat generatornya | [generated-guard](docs/agent-be-axum/generated-guard.md) |
| `/agent-be-axum:setup` | Perintah (Anda yang memulai) | Memasang aturan backend, anti-pattern, kerangka layanan, skrip gate, konfigurasi lint dan tes, serta CI pull request untuk layanan Rust + Axum setelah dry run yang Anda setujui | `/agent-be-axum:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-be-axum/setup.md) |
| `/agent-be-axum:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-be-axum (`--check`), atau memperbaruinya setelah dry run | `/agent-be-axum:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-be-axum/sync.md) |
| `agent-be-axum:reviewer` | Agen | Lapisan lewat privasi modul, kontrak error, query dan migrasi sqlx, serta test | Lewat `/agent-core:review` | Kesalahan query dan lapisan yang tidak terlihat compiler tertangkap saat review | [reviewer](docs/agent-be-axum/reviewer.md) |
| `agent-be-axum:api-endpoint` | Skill | Menambah atau mengubah satu endpoint secara code-first: path, handler beranotasi, satu test merah, lalu hijau, lalu spec diekspor ulang | "add GET /api/orders/{id}", atau `/agent-be-axum:api-endpoint` | Satu endpoint sekali jalan, test lebih dulu, spec dan kode dari satu deklarasi | [api-endpoint](docs/agent-be-axum/api-endpoint.md) |
| `agent-be-axum:db-migration` | Skill | Menulis perubahan skema PostgreSQL sebagai migrasi sqlx baru tanpa downtime (expand, backfill, contract) dan memperbarui cache query offline | "add a column to orders", atau `/agent-be-axum:db-migration` | Perubahan skema yang di-deploy tanpa downtime dan tidak pernah menulis ulang riwayat | [db-migration](docs/agent-be-axum/db-migration.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Review AI dari DeepSeek atas diff pull request, sebagai satu komentar yang diperbarui; tanpa checkout | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk mengulang | Pembaca kedua di setiap pull request dengan biaya satu atau dua sen | [deepseek-review](docs/agent-be-axum/deepseek-review.md) |
| `.github/workflows/quality-gate.yml` | Workflow (opsional) | Pemanggil quality gate reusable milik kit untuk stack ini, di-pin ke satu commit | Jawab `ci-gate=yes` (disarankan); berjalan di setiap pull request | Setiap pull request menjalankan gate yang sama dengan hook pre-commit, dan lebih | [quality-gate](docs/agent-be-axum/quality-gate.md) |

### agent-be-go

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `migration-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit pada migrasi goose yang sudah ada di branch terlindungi (append-only); file migrasi baru tetap bebas | Berjalan sendiri sebelum penulisan file | Migrasi yang mungkin sudah dijalankan database tidak pernah berubah; perbaikan berupa file baru | [migration-guard](docs/agent-be-go/migration-guard.md) |
| `generated-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit tangan pada kode hasil generator (server oapi-codegen, kode query sqlc) dan kontrak OpenAPI yang diekspor | Berjalan sendiri sebelum penulisan file | Perubahan masuk ke spesifikasi atau SQL, bukan ke file yang akan ditimpa generator | [generated-guard](docs/agent-be-go/generated-guard.md) |
| `/agent-be-go:setup` | Perintah (Anda yang memulai) | Memasang aturan backend, anti-pattern, kerangka layanan, skrip gate, konfigurasi lint dan tes, serta CI pull request ke layanan HTTP Go di PostgreSQL setelah dry run yang Anda setujui | `/agent-be-go:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-be-go/setup.md) |
| `/agent-be-go:sync` | Perintah (Anda yang memulai) | Memeriksa repo ini terhadap file terpasang agent-be-go dengan --check (hanya membaca, keluar non-nol bila ada drift atau hook terpasang ganda), atau memperbaruinya setelah dry run yang Anda setujui | `/agent-be-go:sync --check` | Drift dan hook yang terpasang ganda terlihat lewat exit code | [sync](docs/agent-be-go/sync.md) |
| `agent-be-go:reviewer` | Agen | Meninjau diff layanan HTTP Go terhadap aturan AGENTS.md dan .claude/rules (lapisan, kontrak error, akses database, query, tes) dan melaporkan setiap pelanggaran dengan nomor aturannya. Tidak mengubah file. | Lewat `/agent-core:review` | Yang tidak diputuskan linter, seperti handler yang mengerjakan tugas service atau query di dalam loop, tertangkap saat review | [reviewer](docs/agent-be-go/reviewer.md) |
| `agent-be-go:api-endpoint` | Skill | Menambah atau mengubah endpoint HTTP secara kontrak-dulu sebagai tracer bullet: spesifikasi, antarmuka hasil generator, satu tes merah di seam handler, lalu kode yang membuatnya hijau | "add an endpoint", atau `/agent-be-go:api-endpoint` | Spesifikasi, server hasil generator, dan satu tes per respons bergerak bersama | [api-endpoint](docs/agent-be-go/api-endpoint.md) |
| `agent-be-go:db-migration` | Skill | Menulis perubahan skema PostgreSQL sebagai migrasi goose baru tanpa downtime (expand, backfill, contract) dan membangkitkan ulang kode query | "add a column", atau `/agent-be-go:db-migration` | Perubahan skema dirilis tanpa downtime dan tidak pernah menulis ulang riwayat | [db-migration](docs/agent-be-go/db-migration.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Meminta DeepSeek meninjau diff pull request dan mempostingnya sebagai satu komentar yang diperbarui di run berikutnya | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk menjalankan ulang | Pembaca kedua di setiap pull request seharga satu atau dua sen | [deepseek-review](docs/agent-be-go/deepseek-review.md) |
| `.github/workflows/quality-gate.yml` | Workflow (opsional) | Pemanggil quality gate reusable milik kit untuk stack ini, di-pin ke satu commit | Jawab `ci-gate=yes` (disarankan); berjalan di setiap pull request | Setiap pull request menjalankan gate yang sama dengan hook pre-commit, ditambah database yang dibangun dari nol | [quality-gate](docs/agent-be-go/quality-gate.md) |

### agent-be-hono

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `migration-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit tangan pada migrasi Drizzle hasil generator | Berjalan sendiri sebelum penulisan file | Database, log migrasi, dan skema tetap selaras | [migration-guard](docs/agent-be-hono/migration-guard.md) |
| `/agent-be-hono:setup` | Perintah (Anda yang memulai) | Memasang aturan backend, anti-pattern, skrip gate, konfigurasi lint dan tes, serta CI pull request untuk repo Bun + Hono + Drizzle setelah dry run yang Anda setujui | `/agent-be-hono:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-be-hono/setup.md) |
| `/agent-be-hono:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-be-hono (`--check`), atau memperbaruinya setelah dry run | `/agent-be-hono:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-be-hono/sync.md) |
| `agent-be-hono:reviewer` | Agen | Lapisan, kontrak error, akses database, bentuk query, dan indeks | Lewat `/agent-core:review` | Query lambat dan error yang bocor tertangkap saat review | [reviewer](docs/agent-be-hono/reviewer.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Review AI dari DeepSeek atas diff pull request, sebagai satu komentar yang diperbarui; tanpa checkout | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk mengulang | Pembaca kedua di setiap pull request dengan biaya satu atau dua sen | [deepseek-review](docs/agent-be-hono/deepseek-review.md) |
| `.github/workflows/quality-gate.yml` | Workflow (opsional) | Pemanggil quality gate reusable milik kit untuk stack ini, di-pin ke satu commit | Jawab `ci-gate=yes` (disarankan); berjalan di setiap pull request | Setiap pull request menjalankan gate yang sama dengan hook pre-commit, dan lebih | [quality-gate](docs/agent-be-hono/quality-gate.md) |

### agent-deploy

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `/agent-deploy:promote-deploy` | Perintah (Anda yang memulai) | Promosi cadangan saat CI tidak bisa berjalan; Anda sendiri yang push | `/agent-deploy:promote-deploy internal/x` | Produksi tidak basi saat CI mati | [promote-deploy](docs/agent-deploy/promote-deploy.md) |
| `/agent-deploy:setup` | Perintah (Anda yang memulai) | Memasang skrip smoke test setelah deploy, pemicu webhook deploy opsional, dan izin tanya-dulu untuk keduanya setelah dry run yang Anda setujui | `/agent-deploy:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-deploy/setup.md) |
| `/agent-deploy:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-deploy (`--check`), atau memperbaruinya setelah dry run | `/agent-deploy:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-deploy/sync.md) |
| `/agent-deploy:verify-deploy` | Perintah (Anda yang memulai) | Smoke test deploy live dari luar: HTTP 200, URL canonical, robots, sitemap, header keamanan, deploy yang lebih baru dari merge | `/agent-deploy:verify-deploy https://… --pr 42` | Bukti deploy sampai ke produksi | [verify-deploy](docs/agent-deploy/verify-deploy.md) |
| `.github/workflows/deploy.yml` | Workflow (opsional) | POST ke webhook deploy saat pull request di-merge ke `prod`; 3xx atau 4xx berarti gagal | Jawab `deploy-on-merge=yes`, tambahkan `DEPLOY_WEBHOOK_URL` | Deploy mengikuti merge, dan deploy yang ditolak menjadi merah | [deploy](docs/agent-deploy/deploy.md) |
| `.github/workflows/strip-ai.yml` | Workflow (opsional) | Menghapus konfigurasi agen dari `prod` setelah merge, lalu merge balik ke `dev` dan memeriksa keduanya | Jawab `strip-ai=yes`; berjalan setelah setiap merge ke `prod` | Produksi tidak membawa instruksi agen; `dev` tetap menyimpannya | [strip-ai](docs/agent-deploy/strip-ai.md) |

### agent-docs-nextra

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `generated-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit tangan pada halaman dan data hasil generator | Berjalan sendiri sebelum penulisan file | Perubahan masuk ke sumbernya, bukan ke file yang akan ditimpa generator | [generated-guard](docs/agent-docs-nextra/generated-guard.md) |
| `/agent-docs-nextra:setup` | Perintah (Anda yang memulai) | Memasang aturan konten docs, anti-pattern, skrip gate, konfigurasi lint, dan CI pull request untuk repo docs Nextra setelah dry run yang Anda setujui | `/agent-docs-nextra:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-docs-nextra/setup.md) |
| `/agent-docs-nextra:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-docs-nextra (`--check`), atau memperbaruinya setelah dry run | `/agent-docs-nextra:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-docs-nextra/sync.md) |
| `agent-docs-nextra:security-guard` | Agen | Header, CSP, rahasia di hasil export, dan HTML mentah | Minta saat konfigurasi berubah | Export publik tidak membocorkan apa pun | [security-guard](docs/agent-docs-nextra/security-guard.md) |
| `agent-docs-nextra:seo-validator` | Agen | Metadata halaman, struktur heading, robots, dan sitemap | Minta saat konten berubah | Dokumentasi tetap mudah dicari | [seo-validator](docs/agent-docs-nextra/seo-validator.md) |
| `.github/workflows/changelog.yaml` | Workflow (opsional) | Membuat ulang changelog dan referensi API setelah rilis, lalu memanggil ci-cd | Jawab `ci-pipeline=yes`; berjalan setelah merge ke `prod` atau rilis aplikasi | Halaman hasil generator mengikuti rilis aplikasi | [changelog](docs/agent-docs-nextra/changelog.md) |
| `.github/workflows/ci-cd.yaml` | Workflow (opsional) | Build ekspor statis dan unggah ke Cloudflare Worker, dipanggil oleh changelog | Dipanggil oleh `changelog.yaml` | Situs hanya di-deploy setelah halaman barunya masuk | [ci-cd](docs/agent-docs-nextra/ci-cd.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Review AI dari DeepSeek atas diff pull request, sebagai satu komentar yang diperbarui; tanpa checkout | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk mengulang | Pembaca kedua di setiap pull request dengan biaya satu atau dua sen | [deepseek-review](docs/agent-docs-nextra/deepseek-review.md) |
| `.github/workflows/quality-gate.yaml` | Workflow | Pemanggil quality gate reusable milik kit untuk stack ini, di-pin ke satu commit | Dipasang oleh setup; berjalan di setiap pull request ke `dev` atau `prod` | Setiap pull request menjalankan gate yang sama dengan hook pre-commit, dan lebih | [quality-gate](docs/agent-docs-nextra/quality-gate.md) |
| `.github/workflows/react-doctor.yml` | Workflow (opsional) | Temuan React Doctor sebagai komentar dan status commit di pull request; hanya saran | Jawab `react-doctor=yes` | Temuan React muncul di pull request; tidak pernah memblokir | [react-doctor](docs/agent-docs-nextra/react-doctor.md) |

### agent-fe-nextjs

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `generated-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit tangan pada keluaran generator, seperti klien API dari spesifikasi OpenAPI | Berjalan sendiri sebelum penulisan file | Perubahan masuk ke sumbernya, bukan ke file yang akan ditimpa generator | [generated-guard](docs/agent-fe-nextjs/generated-guard.md) |
| `/agent-fe-nextjs:a11y-audit` | Perintah | Audit aksesibilitas file `.tsx`, dilaporkan menurut tingkat keparahan | `/agent-fe-nextjs:a11y-audit src/` | Nama aksesibel, alt text, dan gaya fokus yang hilang ketahuan sebelum rilis | [a11y-audit](docs/agent-fe-nextjs/a11y-audit.md) |
| `/agent-fe-nextjs:plan-fullstack` | Perintah | Merencanakan fitur lintas frontend dan API-nya sebelum kode ditulis | `/agent-fe-nextjs:plan-fullstack invites` | Perubahan kontrak direncanakan, bukan ditemukan belakangan | [plan-fullstack](docs/agent-fe-nextjs/plan-fullstack.md) |
| `/agent-fe-nextjs:review-soc` | Perintah | Memindahkan logika keluar dari komponen, berdasarkan temuan gate | `/agent-fe-nextjs:review-soc` | Komponen tetap mudah diubah | [review-soc](docs/agent-fe-nextjs/review-soc.md) |
| `/agent-fe-nextjs:setup` | Perintah (Anda yang memulai) | Memasang izin, aturan TypeScript dan web, anti-pattern, skrip gate, konfigurasi lint, dan pemanggil CI pull request untuk aplikasi Next.js setelah dry run yang Anda setujui | `/agent-fe-nextjs:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-fe-nextjs/setup.md) |
| `/agent-fe-nextjs:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-fe-nextjs (`--check`), atau memperbaruinya setelah dry run | `/agent-fe-nextjs:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-fe-nextjs/sync.md) |
| `agent-fe-nextjs:i18n-guard` | Agen | Kesetaraan key next-intl dan string yang ditulis langsung | Minta setelah menyentuh katalog pesan | Tidak ada layar yang setengah diterjemahkan | [i18n-guard](docs/agent-fe-nextjs/i18n-guard.md) |
| `agent-fe-nextjs:reviewer` | Agen | Lapisan Next.js, komponen tanpa logika, lapisan data, dan struktur | Lewat `/agent-core:review` | Aturan `AGENTS.md` Anda diperiksa | [reviewer](docs/agent-fe-nextjs/reviewer.md) |
| `agent-fe-nextjs:seo-validator` | Agen | Metadata, canonical, sitemap, gambar OG, dan JSON-LD | Minta setelah perubahan metadata | Halaman tetap mudah ditemukan dan dibagikan | [seo-validator](docs/agent-fe-nextjs/seo-validator.md) |
| `agent-fe-nextjs:react-doctor` | Skill (Anda yang memulai) | Memindai kode React dengan React Doctor CLI milik proyek, atau mengunduh versi yang di-pin sekali setelah Anda setuju; telemetri dimatikan | `/agent-fe-nextjs:react-doctor` | Masalah keamanan, performa, dan a11y ketahuan sebelum commit | [react-doctor](docs/agent-fe-nextjs/react-doctor.md) |
| `agent-fe-nextjs:skeleton` | Skill | Membangun skeleton loading dari komponen asli dan mengukurnya di empat lebar layar | "the skeleton jumps", atau `/agent-fe-nextjs:skeleton` | Tidak ada pergeseran layout saat data datang | [skeleton](docs/agent-fe-nextjs/skeleton.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Review AI dari DeepSeek atas diff pull request, sebagai satu komentar yang diperbarui; tanpa checkout | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk mengulang | Pembaca kedua di setiap pull request dengan biaya satu atau dua sen | [deepseek-review](docs/agent-fe-nextjs/deepseek-review.md) |
| `.github/workflows/quality-gate.yaml` | Workflow | Pemanggil quality gate reusable milik kit untuk stack ini, di-pin ke satu commit | Dipasang oleh setup; berjalan di setiap pull request | Setiap pull request menjalankan gate yang sama dengan hook pre-commit, dan lebih | [quality-gate](docs/agent-fe-nextjs/quality-gate.md) |
| `.github/workflows/react-doctor.yml` | Workflow (opsional) | Temuan React Doctor sebagai komentar dan status commit di pull request; hanya saran | Jawab `react-doctor-ci=yes` | Temuan React muncul di pull request; tidak pernah memblokir | [react-doctor](docs/agent-fe-nextjs/react-doctor.workflow.md) |

### agent-fe-nextjs-static

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `/agent-fe-nextjs-static:a11y-audit` | Perintah | Audit aksesibilitas halaman hasil build di browser sungguhan | `/agent-fe-nextjs-static:a11y-audit` | Menguji apa yang diterima pengunjung | [a11y-audit](docs/agent-fe-nextjs-static/a11y-audit.md) |
| `/agent-fe-nextjs-static:launch-checklist` | Perintah | Tabel PASS / FAIL / MANUAL sebelum peluncuran | `/agent-fe-nextjs-static:launch-checklist https://…` | Tidak ada yang terlupa di hari peluncuran | [launch-checklist](docs/agent-fe-nextjs-static/launch-checklist.md) |
| `/agent-fe-nextjs-static:review` | Perintah | Review situs statis: keamanan export, SEO, a11y, Core Web Vitals, header, dan desain | `/agent-fe-nextjs-static:review` | Menangkap yang terlewat oleh review aplikasi | [review](docs/agent-fe-nextjs-static/review.md) |
| `/agent-fe-nextjs-static:seo-audit` | Perintah | Robots, sitemap, canonical, hreflang, gambar share, dan JSON-LD dari hasil build | `/agent-fe-nextjs-static:seo-audit` | Situs mudah ditemukan dan preview tetap tersembunyi | [seo-audit](docs/agent-fe-nextjs-static/seo-audit.md) |
| `/agent-fe-nextjs-static:setup` | Perintah (Anda yang memulai) | Memasang izin, aturan situs statis, skrip pemeriksa, konfigurasi lint dan anggaran, serta pemanggil CI pull request untuk situs Next.js setelah dry run yang Anda setujui | `/agent-fe-nextjs-static:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-fe-nextjs-static/setup.md) |
| `/agent-fe-nextjs-static:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-fe-nextjs-static (`--check`), atau memperbaruinya setelah dry run | `/agent-fe-nextjs-static:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-fe-nextjs-static/sync.md) |
| `agent-fe-nextjs-static:i18n-guard` | Agen | Routing locale statis, kesetaraan key, dan hreflang | Minta setelah perubahan i18n | Bahasa berjalan tanpa middleware | [i18n-guard](docs/agent-fe-nextjs-static/i18n-guard.md) |
| `agent-fe-nextjs-static:security-guard` | Agen | Header host, CSP berbasis hash, formulir, dan skrip pihak ketiga | Lewat `/agent-fe-nextjs-static:review` | Hosting statis punya jebakannya sendiri | [security-guard](docs/agent-fe-nextjs-static/security-guard.md) |
| `agent-fe-nextjs-static:seo-validator` | Agen | Metadata pencarian dan berbagi situs statis, plus pengindeksan preview | Lewat `/agent-fe-nextjs-static:seo-audit` | Menilai hal yang tidak bisa dinilai skrip | [seo-validator](docs/agent-fe-nextjs-static/seo-validator.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Review AI dari DeepSeek atas diff pull request, sebagai satu komentar yang diperbarui; tanpa checkout | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk mengulang | Pembaca kedua di setiap pull request dengan biaya satu atau dua sen | [deepseek-review](docs/agent-fe-nextjs-static/deepseek-review.md) |
| `.github/workflows/quality-gate.yaml` | Workflow (opsional) | Pemanggil quality gate reusable milik kit untuk stack ini, di-pin ke satu commit | Jawab `ci-gate=yes` (disarankan); berjalan di setiap pull request | Setiap pull request menjalankan gate yang sama dengan hook pre-commit, dan lebih | [quality-gate](docs/agent-fe-nextjs-static/quality-gate.md) |
| `.github/workflows/react-doctor.yml` | Workflow (opsional) | Temuan React Doctor sebagai komentar dan status commit di pull request; hanya saran | Jawab `react-doctor=yes` | Temuan React muncul di pull request; tidak pernah memblokir | [react-doctor](docs/agent-fe-nextjs-static/react-doctor.md) |

### agent-fe-threejs

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `/agent-fe-threejs:setup` | Perintah (Anda yang memulai) | Memasang aturan scene 3D, pemeriksa anggaran aset, dan panduan menambah skill 3D lewat referensi setelah dry run yang Anda setujui | `/agent-fe-threejs:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-fe-threejs/setup.md) |
| `/agent-fe-threejs:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-fe-threejs (`--check`), atau memperbaruinya setelah dry run | `/agent-fe-threejs:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-fe-threejs/sync.md) |

### agent-ios-swiftui

| Komponen | Jenis | Fungsinya | Cara pakai | Manfaatnya | Dokumen |
| --- | --- | --- | --- | --- | --- |
| `generated-guard` | Hook (PreToolUse pada edit berkas) | Menolak edit tangan pada klien API hasil generator dan salinan spesifikasi OpenAPI dari backend | Berjalan sendiri sebelum penulisan file | Klien hanya berubah lewat generatornya, jadi selalu cocok dengan spesifikasinya | [generated-guard](docs/agent-ios-swiftui/generated-guard.md) |
| `/agent-ios-swiftui:a11y-audit` | Perintah | Menjalankan audit aksesibilitas UI test di simulator, lalu membaca view untuk label dan trait; hanya melapor | `/agent-ios-swiftui:a11y-audit` | Kontras, Dynamic Type, dan label yang hilang ketahuan di simulator sebelum rilis | [a11y-audit](docs/agent-ios-swiftui/a11y-audit.md) |
| `/agent-ios-swiftui:setup` | Perintah (Anda yang memulai) | Memasang aturan iOS, anti-pattern, skrip gate, konfigurasi SwiftLint, swift-format dan xcconfig, tipe problem beserta tesnya, hook pre-commit, serta CI pull request ke app SwiftUI setelah dry run yang Anda setujui | `/agent-ios-swiftui:setup`, sekali per repo | Plugin tidak bisa membawa izin atau aturan; Anda melihat setiap penulisan lebih dulu | [setup](docs/agent-ios-swiftui/setup.md) |
| `/agent-ios-swiftui:sync` | Perintah (Anda yang memulai) | Memeriksa repo terhadap file yang dipasang agent-ios-swiftui (`--check`), atau memperbaruinya setelah dry run | `/agent-ios-swiftui:sync --check` | Pergeseran dan hook yang terpasang dua kali terlihat lewat kode keluar | [sync](docs/agent-ios-swiftui/sync.md) |
| `agent-ios-swiftui:i18n-guard` | Agen | Teks yang melewati String Catalog, locale yang hilang, pesan kode error, dan format angka dan tanggal | Minta setelah mengubah teks view atau String Catalog | Tidak ada layar yang menampilkan key atau teks yang belum diterjemahkan | [i18n-guard](docs/agent-ios-swiftui/i18n-guard.md) |
| `agent-ios-swiftui:reviewer` | Agen | View yang hanya merender, model layar, paket logika, konkurensi, kode error, token, tes, dan aksesibilitas | Lewat `/agent-core:review` | Logika di view dan error yang dipilih dari status tertangkap saat review | [reviewer](docs/agent-ios-swiftui/reviewer.md) |
| `agent-ios-swiftui:openapi-client-update` | Skill | Menyalin spesifikasi backend, meregenerasi klien, menambah panggilan package, dan memetakan setiap kode error baru beserta pesannya di setiap locale | "the backend added an error code", atau `/agent-ios-swiftui:openapi-client-update` | Kode error baru menggagalkan build sampai setiap layar memetakannya | [openapi-client-update](docs/agent-ios-swiftui/openapi-client-update.md) |
| `agent-ios-swiftui:swiftui-screen` | Skill | Membangun satu layar sebagai tracer bullet: seam yang disepakati, tes model layar merah lalu hijau, view, string katalog, dan audit aksesibilitas | "add an order detail screen", atau `/agent-ios-swiftui:swiftui-screen` | Setiap layar datang lengkap dengan tes, terjemahan, dan audit | [swiftui-screen](docs/agent-ios-swiftui/swiftui-screen.md) |
| `.github/workflows/deepseek-review.yml` | Workflow (opsional) | Review AI dari DeepSeek atas diff pull request, sebagai satu komentar yang diperbarui; tanpa checkout | Jawab `deepseek-review=yes`, tambahkan `DEEPSEEK_API_KEY`; komentari `/ask-deepseek` untuk mengulang | Pembaca kedua di setiap pull request dengan biaya satu atau dua sen | [deepseek-review](docs/agent-ios-swiftui/deepseek-review.md) |
| `.github/workflows/quality-gate.yml` | Workflow (opsional) | Pemanggil quality gate reusable milik kit untuk app iOS, di-pin ke satu commit: job Linux lalu job macOS | Jawab `ci-gate=yes` (disarankan); berjalan di setiap pull request | Job Linux menangkap yang tidak butuh Mac sebelum menit macOS terpakai | [quality-gate](docs/agent-ios-swiftui/quality-gate.md) |
<!-- catalog:end -->

</details>

## Konfigurasi

Hook membaca `.claude/agent-config.json` di repo Anda. Semua key opsional, dan key yang Anda isi
menggantikan default-nya secara utuh. Tabel lengkap beserta default ada di
[README agent-core](plugins/agent-core/README.md#configuration).

### Resep kustomisasi

Setiap resep di bawah sudah dijalankan terhadap hook; hasilnya ditunjukkan.

**Lindungi branch tambahan.** Pertahankan default dan tambahkan milik Anda:

```json
{ "protectedBranches": ["dev", "prod", "main", "master", "release"] }
```

`git push origin release` dari Claude lalu ditolak: `[safety] BLOCKED: pushing to a protected
branch (dev/prod/main/master/release) is not allowed.`

**Jaga folder hasil generator lainnya** (agent-fe-nextjs, agent-docs-nextra):

```json
{ "generatedPaths": ["src/lib/api/generated", "src/generated", "openapi.json", "openapi.yaml", "openapi.yml", "src/gen"] }
```

**Matikan satu guard.** `"generatedPaths": []` atau `"migrationsDirs": []` mematikan guard itu di
repo ini. Hook lain tidak punya sakelar per hook; lihat
[Apa yang diblokir](#apa-yang-diblokir-dan-cara-mematikannya).

**Lindungi path lain dari `rm -r`:**

```json
{ "protectedPaths": ["src", "app", "components", "content", "tests", "scripts", ".claude", ".github", ".git", "docs/adr"] }
```

**Biarkan wrapper diteruskan ke perintah yang dijalankannya:**

```json
{ "commandWrappers": ["dotenvx run -f= --env-file="] }
```

`dotenvx run -f .env.local -- git push origin main` lalu dinilai sebagai `git push origin main`.

**Jaga tool SQL produksi dengan nama lain:**

```json
{ "dbWriteGuard": { "toolPattern": "mcp__analytics-prod__query" } }
```

**Dapatkan peringatan saat satu file terjemahan berubah tanpa pasangannya:**

```json
{ "localePairs": [["messages/en.json", "messages/id.json"]] }
```

post-edit lalu menambahkan: `messages/en.json changed but messages/id.json did not.`

**Tulis aturan Anda sendiri.** Tambahkan file Markdown di `.claude/rules/` dengan daftar `paths:` di
frontmatter-nya, supaya hanya dimuat untuk file yang cocok:

```markdown
---
paths:
  - 'src/payments/**'
---

# Payments

- Amounts are integers in the smallest currency unit. Never floats.
```

**Tambahkan anti-pattern.** Salin file yang sudah ada di `.claude/anti-patterns/`, pertahankan
bentuknya (gejala, penyebab, perbaikan, tanda), dan tambahkan satu baris di `INDEX.md`. Atau jalankan
`/agent-core:learn-session` di akhir sesi yang menemukan jebakan itu.

## Apa yang diblokir, dan cara mematikannya

| Apa | Diblokir oleh | Mengapa | Lakukan ini sebagai gantinya | Cara mematikan |
| --- | --- | --- | --- | --- |
| Push ke atau hapus `dev`, `prod`, `main`, `master` | safety-check, mcp-guard | Branch yang dilindungi berubah lewat PR | Push branch kerja, `/agent-core:create-pr`; push rilis adalah milik Anda dengan `!` | `protectedBranches` |
| `rm -r` pada path yang dilindungi, repo, atau home; `find -delete` | safety-check | Pekerjaan yang mungkin tidak disimpan git | `git rm -r <path>`; file sekali pakai bernama `zz-*` | `protectedPaths` |
| `reset --hard`, `clean -f`, `checkout .`, `stash` tanpa path | safety-check | Menghapus pekerjaan sesi lain | Sebutkan path Anda | tidak ada: jalankan sendiri dengan `!` |
| `--no-verify`, `HUSKY=0`, `SKIP=` | safety-check | Gate adalah batasnya | Perbaiki yang dilaporkan gate | tidak ada |
| Pembacaan atau penulisan shell atas file `.env*` asli | safety-check (+ sandbox, aturan deny) | Rahasia masuk transkrip | `scripts/env/show.sh`; `set.sh` setelah `! bun unlock env` | tidak ada; sandbox bisa dimatikan di `.claude/settings.json` |
| Claude menjalankan `unlock` | safety-check | Hanya Anda yang membuka kunci | Anda menjalankan `! bun unlock env` | tidak ada |
| Perubahan guard lewat shell: hook, `scripts/check/hook-probes.*`, `scripts/ops/unlock.sh`, `scripts/env/`, file yang menyalakan guard | safety-check | Guard yang bisa ditulis ulang Claude tidak menjaga apa pun | Edit tool, tempat Anda melihat diff-nya; atau jalankan sendiri dengan `!` | tidak ada |
| Penulisan SQL produksi | db-guard | Data produksi | `! bun unlock db` | `dbWriteGuard.toolPattern`, atau biarkan server baca-saja |
| Edit tangan pada kode hasil generator | generated-guard | Hilang di generasi berikutnya | Ubah sumbernya, jalankan generator | `"generatedPaths": []` |
| Edit tangan pada migrasi | migration-guard | Riwayat tidak boleh berubah | Buat migrasi baru | `"migrationsDirs": []` |

Untuk membungkam satu plugin di satu repo hanya untuk Anda:
`claude plugin disable <plugin>@agent-config-kit --scope local` (matikan plugin stack sebelum
agent-core, karena plugin stack bergantung padanya). Halaman setiap hook punya bagian "How to
disable".

## Membuka kunci .env dan database produksi

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/unlock-flow-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/unlock-flow-light.svg">
  <img src="docs/assets/unlock-flow-light.svg" alt="Rahasia tetap terkunci sampai Anda membukanya: file .env terkunci secara default; Anda sendiri yang menjalankan ! bun unlock env; agen mengedit lewat helper yang menjaga nilai tetap tersamar; kunci menutup sendiri setelah 20 menit. Dua target: env (20 menit) dan db (15 menit, penulisan ke produksi).">
</picture>

Ada dua hal yang terkunci secara default, dan hanya Anda yang bisa membukanya. Ketik perintahnya
dengan `!` di depan, supaya berjalan sebagai Anda, di luar hook Claude:

| Repo Anda memakai | Buka `.env*` (20 mnt) | Buka penulisan DB (15 mnt) | Kunci semuanya |
| --- | --- | --- | --- |
| bun | `! bun unlock env` | `! bun unlock db` | `! bun unlock off` |
| npm | `! npm run unlock env` | `! npm run unlock db` | `! npm run unlock off` |
| pnpm | `! pnpm unlock env` | `! pnpm unlock db` | `! pnpm unlock off` |
| yarn | `! yarn unlock env` | `! yarn unlock db` | `! yarn unlock off` |
| tanpa Node (Python) | `! ./scripts/ops/unlock.sh env` | `! ./scripts/ops/unlock.sh db` | `! ./scripts/ops/unlock.sh off` |

- `status` menunjukkan apa yang terbuka dan sampai kapan; tambahkan jumlah menit (1 sampai 240)
  untuk memilih durasinya: `! bun unlock env 5`.
- Meminta di chat tidak membuka apa pun. Claude yang menjalankan perintah itu akan ditolak.
- Terkunci atau tidak, Claude boleh menampilkan daftar isi file `.env` dengan
  `bash scripts/env/show.sh <file>` (rahasia disamarkan) dan membaca database dengan satu pernyataan
  baca-saja.
- Bentuk package manager membutuhkan script `unlock` di `package.json`, yang ditambahkan setup jika
  repo punya `package.json`.

Mekanisme lengkapnya, beserta batas-batasnya yang jujur: [docs/unlock.md](docs/unlock.md).

## Penyiapan untuk tim

Commit `.claude/agent-config-kit.lock` dan file yang ditulis setup: lock itulah yang menyalakan hook
untuk setiap orang yang meng-clone repo. Pertanyaan `team-plugins` saat setup (rekomendasinya
**yes**) juga menambahkan ini ke `.claude/settings.json`, sehingga Claude Code menawarkan
marketplace dan agent-core kepada setiap rekan setim ketika mereka memercayai folder itu:

```json
{
  "extraKnownMarketplaces": {
    "agent-config-kit": {
      "source": { "source": "github", "repo": "adhibuchori/agent-config-kit" }
    }
  },
  "enabledPlugins": {
    "agent-core@agent-config-kit": true
  }
}
```

Tambahkan plugin stack Anda di sebelahnya, misalnya `"agent-fe-nextjs@agent-config-kit": true`,
atau jalankan `claude plugin install agent-fe-nextjs@agent-config-kit --scope project`, yang menulis
baris itu.

## Agent lain

Guard kit ini adalah hook Claude Code, dan skrip yang sama bisa menilai tool call dari empat agent
lain. Sebuah jembatan menerjemahkan payload hook tiap agent menjadi payload yang dikirim Claude
Code, menjalankan hook yang dipasang plugin kit, lalu menjawab dengan protokol agent itu sendiri.
Jadi penolakannya adalah baris `BLOCKED:` yang sama di mana pun
([ADR 0008](docs/adr/0008-one-guard-engine-many-agents.md)).

| Agent | Konfigurasi hook | Penolakan dikirim sebagai | Hook umpan balik |
| --- | --- | --- | --- |
| Codex CLI | `.codex/hooks.json` | `permissionDecision: deny` | ya |
| Grok Build (dulu Cursor), aplikasi desktop | `.cursor/hooks.json` | `permission: deny` | ya |
| Grok Build, versi terminal (`grok`) | `.grok/hooks/agent-config-kit.json` | `decision: deny`, exit 2 | ya |
| Antigravity | `.agents/hooks.json` | `decision: deny` | tidak: PostToolUse-nya tidak mengembalikan apa pun ke model |
| Gemini CLI | `.gemini/settings.json` | exit 2, alasannya di stderr | ya |

Keempatnya mendapat guard, `AGENTS.md`, dan gate; aturan, perintah, agent review, dan skill tetap
milik Claude Code. Jembatan ini diuji dengan payload yang dijelaskan dokumentasi tiap agent dan
belum dijalankan dari awal sampai akhir di keempat agent itu. [docs/agents.md](docs/agents.md)
(berbahasa Inggris) memuat langkah pemasangan, apa yang didapat tiap agent, dan di mana kit berada
ketika sebuah orchestrator menjalankan subagent (di repo, di bawah semuanya).

## Cocok dipakai bersama: RTK dan Ponytail

Dua tool yang mungkin sudah Anda pakai. Keduanya opsional dan Anda pasang sendiri: kit ini tidak
pernah memasang salah satunya, dan tidak ada bagiannya yang membutuhkan keduanya.

### Memakai RTK

[RTK](https://github.com/rtk-ai/rtk) adalah proxy command line yang memendekkan output perintah
umum sebelum agen membacanya. Hook Claude Code miliknya menulis ulang perintah yang dijalankan agen,
misalnya `git diff` menjadi `rtk git diff`.

| Topik | Cara kit menanganinya |
| --- | --- |
| Pemasangan | Opsional. Kit ini tidak pernah memasang RTK dan bekerja sama saja tanpanya. |
| Guard | safety-check membaca `rtk <perintah>` dan `rtk proxy <perintah>` (juga `rtk err`, `test`, dan `summary`) sebagai perintah yang dijalankannya, jadi `rtk git push --force origin main` ditolak sama seperti push biasa. Pembaca file milik RTK (`rtk read`, `smart`, `json`, `log`) dihitung sebagai `cat`. 37 baris probe membuktikannya ke dua arah. |
| Output persis | Langkah yang memutuskan dari apa yang dicetak sebuah perintah (`git diff --cached` yang kosong, seluruh diff yang dibaca review, path yang harus di-unstage, status CI) harus melihat semuanya, sedangkan ringkasan RTK bisa membuang baris atau mencetak baris padahal tidak ada apa-apa. Pemeriksaan yang berjalan di dalam skrip (`gates.sh`, `pr-ready.sh`, `secrets.sh`, `ci-env.sh`) tidak pernah ditulis ulang. Bila sebuah command atau agen menjalankan git, grep, atau gh sendiri, ia meminta `rtk proxy <perintah>` saat RTK terpasang, yang menjalankan perintah tanpa filter. |

Untuk melihat apa yang akan dilakukan RTK pada sebuah perintah, `rtk rewrite "git diff --cached"`
mencetak bentuk hasil tulis ulangnya.

### Ponytail

[Ponytail](https://github.com/DietrichGebert/ponytail) (MIT) adalah plugin pribadi yang membuat
agen menaiki sebuah tangga sebelum menulis kode: apakah ini perlu ada, apakah sudah ada di codebase,
di standard library, fitur bawaan platform, dependensi yang sudah terpasang. Kit ini menyatakan
tangga yang sama sebagai satu aturan (`working-agreements.md`, dan Rule 2 di `AGENTS.md` starter
setiap stack), jadi keduanya sejalan. Ponytail tidak ada di marketplace ini; pasang dari
marketplace-nya sendiri:

```text
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail
```

Jalankan dalam mode **`lite`**: `PONYTAIL_DEFAULT_MODE=lite`, atau `/ponytail lite` di dalam sesi.
Mode bawaannya `full` dan mode `ultra` mengejar diff terpendek dan menantang kebutuhannya, yang bisa
melewatkan pekerjaan yang diwajibkan gate, seperti tes yang menjaga coverage tetap 100% atau komentar
dokumentasi yang diminta sebuah aturan, sehingga commit kemudian gagal. `lite` membangun apa yang
diminta dan hanya menyebutkan opsi yang lebih malas.

## CI/CD sekilas

Setiap workflow yang dipasang kit berawal dari pull request: yang dibuka atau diperbarui, komentar
di sebuah pull request, atau pull request yang di-merge. Tidak ada yang berjalan saat push atau
sesuai jadwal, dan tidak ada Dependabot ([ADR 0004](docs/adr/0004-pull-request-only-ci.md)).

```mermaid
flowchart LR
    accTitle: Workflow mana yang berjalan kapan
    accDescr: Pull request yang dibuka atau diperbarui menjalankan quality gate di kelompok runner cepat, serta CodeQL, dependency review, lint workflow, dan React Doctor di kelompok standar. Saat dibuka, dibuka kembali, atau ditandai siap, dan saat orang tepercaya berkomentar /ask-deepseek, review DeepSeek yang opsional berjalan. Pull request yang di-merge ke prod menjalankan workflow deploy dan strip yang opsional, dan di situs dokumentasi changelog beserta build ci-cd-nya.
    PR[pull request dibuka atau diperbarui] --> QG[quality-gate<br/>runner cepat]
    PR --> CHECKS[codeql, dependency-review,<br/>workflows-lint, react-doctor]
    PR -->|dibuka, dibuka kembali, siap| DS[deepseek-review]
    ASK["komentar /ask-deepseek<br/>oleh owner, member, atau collaborator"] --> DS
    MERGE[di-merge ke prod] --> DEPLOY[deploy]
    MERGE --> STRIP[strip-ai]
    MERGE --> DOCS[changelog, lalu ci-cd<br/>situs dokumentasi]
```

| Workflow | Berjalan saat | Runner | Biayanya | Secret |
| --- | --- | --- | --- | --- |
| `quality-gate` | setiap pull request ke branch milik stack | `CI_RUNNER_FAST`, lalu `CI_RUNNER`, lalu `ubuntu-latest` | satu job beberapa menit | tidak ada |
| `codeql` | setiap pull request | `CI_RUNNER`, lalu `ubuntu-latest` | beberapa menit per bahasa; gratis di repositori publik, GitHub Code Security di repositori privat | tidak ada (variabel `CODE_SECURITY` di repositori privat) |
| `dependency-review` | setiap pull request | `CI_RUNNER`, lalu `ubuntu-latest` | kurang dari satu menit | tidak ada |
| `workflows-lint` | pull request yang menyentuh `.github/` atau `actions/` | `CI_RUNNER`, lalu `ubuntu-latest` (butuh Docker) | sekitar satu menit | tidak ada |
| `react-doctor` (opsional) | pull request dibuka atau diperbarui | `CI_RUNNER`, lalu `ubuntu-latest` | beberapa menit; melapor ke layanan skor vendor | tidak ada |
| `deepseek-review` (opsional) | pull request ke `dev`, `main`, atau `master` dibuka, dibuka kembali, atau ditandai siap; `/ask-deepseek` | `CI_RUNNER`, lalu `ubuntu-latest` | kurang dari satu menit, ditambah token DeepSeek: biasanya satu atau dua sen, paling banyak sekitar sepuluh sen dolar AS | `DEEPSEEK_API_KEY` |
| `deploy` (opsional) | pull request di-merge ke `prod` | `CI_RUNNER`, lalu `ubuntu-latest` | beberapa detik; lebih lama hanya saat platform sibuk (percobaan ulang dalam 12 menit) | `DEPLOY_WEBHOOK_URL`; `DOCS_DISPATCH_TOKEN` untuk memberi tahu situs dokumentasi |
| `strip-ai` (opsional) | pull request di-merge ke `prod` | `CI_RUNNER`, lalu `ubuntu-latest` | kurang dari satu menit | tidak ada (token job itu sendiri yang melakukan push) |
| `changelog`, lalu `ci-cd` (docs-nextra, opsional) | pull request di-merge ke `prod`; event `app-deployed` dari aplikasi | `CI_RUNNER`; build-nya mendahulukan `CI_RUNNER_FAST` | beberapa menit | `APP_REPO_TOKEN`, `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` |

**Pembagian runner.** Dua variabel repositori memilih runner, dan tidak ada yang ditulis mati. Job
yang ditunggu seseorang (quality gate dan build dokumentasi) mendahulukan `CI_RUNNER_FAST`; sisanya
(pemeriksaan yang bersifat saran, review AI, semua yang berjalan setelah merge) memakai
`CI_RUNNER`. Runner menagih tiap job per menit yang dimulai, jadi runner yang lebih cepat dan
berbayar baru menghemat di atas satu menit: tempatkan job menurut siapa yang menunggu hasilnya.
Gate yang memblokir merge, satu-satunya job yang tidak boleh mati atau macet, masuk ke pool cepat;
semua yang boleh gagal tanpa memblokir siapa pun memakai menit termurah. Biarkan keduanya kosong
dan semuanya berjalan di `ubuntu-latest`; isi `CI_RUNNER_FAST` saja untuk memindahkan gate saja,
misalnya ke Blacksmith dengan `gh variable set CI_RUNNER_FAST --body blacksmith-2vcpu-ubuntu-2404`.
Di repositori private, cara ini memakai dua kuota gratis: 2.000 menit sebulan dari GitHub (paket
Free) untuk sisanya, dan kuota milik penyedia (Blacksmith: 3.000) untuk gate. Setiap reusable workflow juga menerima input `runs-on`. File
`.claude/CI-RUNNERS.example.md` yang terpasang berisi kombinasinya, uji anggaran yang aman, dan
jalan keluarnya.

**Satu-satunya pemicu komentar.** `/ask-deepseek` adalah satu-satunya workflow yang menjawab
komentar, dan `scripts/workflow-policy.py` menjaga bentuknya: komentar di pull request oleh owner,
member, atau collaborator repositori; hanya `contents: read` dan `pull-requests: write`; tanpa
checkout, jadi tidak ada kode pull request yang berjalan; diff dibaca lewat API sebagai data. GitHub
menjalankan pemicu komentar dari salinan file di branch default, jadi pull request tidak bisa
mengubahnya, dan pull request dari fork tidak pernah dikirim.

## CI: workflow yang dapat dipakai ulang

Setiap stack punya quality gate reusable di repo ini: `fe-nextjs-quality-gate.yml`,
`fe-nextjs-static-quality-gate.yml`, `be-hono-quality-gate.yml`, `ai-fastapi-quality-gate.yml`,
`docs-nextra-quality-gate.yml`, `be-go-quality-gate.yml`, `be-axum-quality-gate.yml`, dan
`ios-swiftui-quality-gate.yml` (job Linux untuk pemeriksaan statis, lalu build macOS, lalu satu
check gabungan). Pertanyaan `ci-gate` saat setup memasang pemanggil seperti ini
(semua input opsional):

```yaml
name: Quality Gate

on:
  pull_request:
    branches: [dev, prod, main, master]

permissions:
  contents: read

jobs:
  quality-gate:
    permissions:
      contents: read
    uses: adhibuchori/agent-config-kit/.github/workflows/fe-nextjs-quality-gate.yml@<40-hex commit sha> # v1.0.0
    with:
      coverage-threshold: 100
```

- **Pin dengan SHA** (seperti di atas) untuk gate yang tidak pernah berubah diam-diam;
  `/<plugin>:sync` membawa pin berikutnya saat rilis plugin memindahkannya. `@v1` mengikuti rilis
  1.x terbaru, jika Anda lebih suka pembaruan tanpa sync.
- **Ditahan sampai di-pin.** Template pemanggil tidak bisa mem-pin commit yang memuat dirinya
  sendiri, jadi sebuah rilis lebih dulu mengirim pemanggilnya dengan placeholder berisi nol, lalu
  mem-pin-nya di rilis lanjutan ([RELEASING.md](RELEASING.md)). Selama pemanggil masih memegang
  placeholder, setup tidak memasangnya: draf menampilkan `warn … not installed`, `sync --check`
  mencantumkannya sebagai `held`, dan `/<plugin>:sync` pertama setelah rilis yang sudah di-pin
  memasangnya.
- **Hanya pull request.** Tanpa `push:`, tanpa jadwal, tanpa Dependabot: CI berjalan saat sebuah PR
  memintanya.
- **Hak akses minimum.** `contents: read`, tanpa `secrets: inherit`, dan checkout tidak menyimpan
  token.
- Input umum: `runs-on` (kosong berarti memakai variabel repo `CI_RUNNER_FAST`, lalu `CI_RUNNER`,
  lalu `ubuntu-latest`), `timeout-minutes`, `strict`, `base-ref`, `env-file` (file `*.example` berisi
  nilai tiruan yang di-commit), `ignore-scripts`, `package-manager`, `node-version`, `bun-version`,
  `coverage-threshold`. Header setiap file workflow mendokumentasikan inputnya.
- Bentuk self-repository yang dipakai gate untuk memanggil action-nya membutuhkan github.com dengan
  runner 2.336.0 atau lebih baru (runner milik GitHub sudah memenuhinya). GitHub Enterprise Server
  belum mendukungnya.

Tiga reusable workflow lain ada di balik pemanggil opsional. Masing-masing menerima input `runs-on`
(kosong berarti `CI_RUNNER`, lalu `ubuntu-latest`) dan `timeout-minutes`; semua input opsional, dan
setiap secret diteruskan berdasarkan namanya.

| Reusable workflow | Pemanggil yang dipasang setup | Input | Secret |
| --- | --- | --- | --- |
| `deepseek-review.yml` | `.github/workflows/deepseek-review.yml` (setiap stack, `deepseek-review=yes`) | `instructions`, `exclude`, `model` (`deepseek-v4-pro`; `deepseek-flash` lebih murah), `base-url`, `max-diff-bytes` (100.000), `max-tokens` (16.384), `reasoning-effort` (`low`) | `DEEPSEEK_API_KEY` (tanpanya job lolos dan tidak mengirim apa pun) |
| `deploy-webhook.yml` | `.github/workflows/deploy.yml` (agent-deploy, `deploy-on-merge=yes`) | `ref` (branch tujuan merge pull request), `retry-delays` (`30 90 180`), `webhook-timeout`, `docs-repository` | `DEPLOY_WEBHOOK_URL` (praktis wajib: tanpanya job gagal), `DOCS_DISPATCH_TOKEN` |
| `strip-ai.yml` | `.github/workflows/strip-ai.yml` (agent-deploy, `strip-ai=yes`) | `prod-branch` (`prod`), `dev-branch` (`dev`), `paths`, `extra-paths`, `back-merge` | tidak ada: token job itu sendiri, dengan `contents: write` |

Tidak satu pun melakukan checkout kode yang tidak dibutuhkannya: review dan deploy tidak melakukan
checkout sama sekali, dan strip melakukan checkout branch produksi tanpa menyimpan token.

## Model keamanan

- **Guard berjalan di mesin Anda.** Hook, `bin/`, dan `libexec/` adalah skrip yang membaca input
  JSON-nya dan file di repo Anda. Semuanya tidak membuka koneksi jaringan, tidak mengirim
  telemetri, dan tidak mengunduh apa pun saat berjalan; CI memeriksa hal itu untuk setiap skrip hook.
- **Yang memakai jaringan, dan hanya saat Anda memulainya:** langkah GitHub
  (`/agent-core:create-pr`, `merge-pr`, `resolve-pr-review`, `ship`, `promote`, `branch-cleanup`),
  perintah deploy (`/agent-deploy:verify-deploy`, `promote-deploy`, serta `trigger-deploy.sh` yang
  opsional dan mengirim ke webhook deploy Anda), dan `/agent-fe-nextjs:react-doctor`, yang memakai
  React Doctor CLI milik proyek Anda atau bertanya dulu sebelum mengunduh versi yang di-pin sekali.
  Gate Anda sendiri bisa menghubungi registry paket (audit dependensi), dan server MCP di
  `.mcp.json` baru berjalan setelah Claude Code bertanya kepada Anda.
- **CI hanya menjawab pull request.** Workflow berjalan pada event pull request dan `workflow_call`,
  dengan `contents: read` sebagai bawaan, action yang di-pin ke SHA, checkout yang tidak menyimpan
  token, dan secret yang diteruskan berdasarkan nama. Satu-satunya pemicu komentar, `/ask-deepseek`,
  dibatasi untuk pemberi komentar tepercaya dan tidak menjalankan kode pull request
  ([CI/CD sekilas](#cicd-sekilas)).
- **Guard gagal dalam keadaan tertutup (fail closed).** Di Claude Code hanya exit 2 yang memblokir;
  crash atau timeout akan meloloskan panggilan. Karena itu setiap guard menolak apa yang tidak bisa
  diperiksanya (input rusak, python3 tidak ada, proses menggantung), dan setiap hook umpan balik
  diam saat gagal.
- **Setiap aturan dibuktikan dua arah.** 885 baris probe menyatakan apa yang wajib diblokir
  safety-check (594) dan apa yang wajib diloloskan (291); harness probe milik kit menjalankan 2.388
  probe terhadap skrip plugin; 2.099 tes bats mencakup hook, mesin setup, pemeriksa stack, dan skrip
  CI, di macOS (bash 3.2) dan Ubuntu. Silakan audit: [tests/hooks/](tests/hooks/safety-probes.bats),
  [tests/setup/](tests/setup/check.bats).
- **Tidak ada yang dipasang diam-diam.** Setup menampilkan draf, baru menulis setelah **go**, tidak
  pernah menimpa atau menghapus file, dan langkah penulisannya butuh prompt izin kedua.
- **Berlapis, bukan satu tembok.** Hook membaca teks perintah; aturan `deny` di
  `.claude/settings.json` dan sandbox Bash Claude Code (yang ditegakkan sistem operasi) menjadi
  cadangannya. Apa yang tidak dihentikan oleh tiap lapisan dijelaskan di [docs/unlock.md](docs/unlock.md).
- **Aturan allow tetap sempit.** Izin yang dipasang setup hanya meloloskan script bernama (misalnya
  `bun run test`, `uv run pytest`); `bun run`, `uv run`, atau `npx` tanpa nama akan menjalankan kode
  apa pun tanpa prompt, dan `docker compose` (yang bisa menghapus volume) selalu bertanya dulu.
- **Laporkan cara melewati guard secara privat**: [SECURITY.md](SECURITY.md). Cara melewati guard
  termasuk celah keamanan.

## Biaya dan beban tambahan

Diukur di Apple M5 dengan `/bin/bash` 3.2 macOS dan python3 3.14, median dari 25 kali jalan per hook:

| Apa | Biaya |
| --- | --- |
| Hook di repo yang **belum** ikut serta | sekitar 41 ms, lalu exit 0 tanpa membaca apa pun |
| safety-check untuk satu perintah | sekitar 100–110 ms |
| db-guard, mcp-guard, post-edit (tanpa formatter terpasang) | sekitar 70 ms masing-masing |
| post-commit, prompt-intent, session-start, setup-check | sekitar 42–62 ms |
| Blok `CLAUDE.md` yang ditambahkan setup (agent-core + agent-fe-nextjs) | 1.498 byte, 25 baris |
| Konteks yang selalu dimuat setelah setup baru (`CLAUDE.md` starter + blok + aturan tanpa `paths`) | agent-core 5,5 KB, fe-nextjs 14,5 KB, fe-nextjs-static 9,3 KB, be-hono 14,7 KB, ai-fastapi 13,8 KB, docs-nextra 13,8 KB, be-go 6,5 KB, be-axum 6,6 KB, ios-swiftui 6,5 KB; `ai-config.sh` gagal di atas 15.000 byte |
| Deskripsi perintah, agen, dan skill yang didaftar Claude Code | agent-core 4,5 KB; tiap plugin stack 0,3–2,5 KB |
| CI | hanya berjalan di pull request; tidak ada saat push, tidak ada jadwal |
| Review DeepSeek yang opsional | biasanya satu atau dua sen per pull request, paling banyak sekitar sepuluh sen dolar AS (diff dan jawabannya dibatasi); setiap komentar menampilkan tokennya |

Formatter atau linter yang dijalankan post-edit menambah waktunya sendiri (timeout 60 detik).

**Dalam token.** Permintaan pertama dari sesi satu giliran, Claude Sonnet, Claude Code 2.1.332,
agent-core dan agent-fe-nextjs, diukur pada 1 Desember 2026:

| Repo | Token | Tambahan |
| --- | --- | --- |
| Repo kosong, tanpa plugin | 33.095 | tidak ada |
| Kedua plugin terpasang, tanpa setup | 34.319 | +1.224 |
| lite, sandbox mati | 34.947 | +1.852 |
| lite, sandbox nyala | 39.699 | +6.604 |
| full, sandbox mati | 39.585 | +6.490 |
| full, sandbox nyala (jawaban yang disarankan sampai v1.6.2) | 44.308 | +11.213 |

Baris sandbox adalah instruksi sandbox milik Claude Code sendiri, sekitar 4.740 token, yang
dinyalakan `sandbox=yes` di kedua profil. Satu halaman yang dibangun dari satu prompt memakan sekitar
tiga kali token dengan full dibanding tanpa kit, dan tidak lebih banyak dengan lite; tampilan
halamannya sama saja. [docs/measured.md](docs/measured.md) (berbahasa Inggris) memuat seluruh uji dan
batasannya.

## Keterbatasan

- **Plugin tidak bisa membawa izin atau `.claude/rules/`.** Itulah alasan setup ada: ia memasangnya
  ke repo Anda setelah dry run ([ADR 0001](docs/adr/0001-plugins-cannot-carry-permissions.md)).
- **claude.ai dan Cowork tidak memasang plugin yang punya folder `bin/`.** Mesin setup agent-core ada
  di `bin/`, jadi kit ini membutuhkan Claude Code itu sendiri (CLI atau ekstensi IDE).
- **Agent lain mendapat guard, bukan plugin.** Codex, Grok Build (dulu Cursor), Antigravity, dan
  Gemini CLI menjalankan hook guard lewat jembatan dan membaca `AGENTS.md` sendiri; aturan,
  perintah, agent review, dan skill adalah komponen Claude Code
  ([docs/agents.md](docs/agents.md)).
- **Prasyarat:** bash 3.2 atau lebih baru, git, python3 3.8 atau lebih baru (analyzer perintah,
  db-guard, dan setup membutuhkannya), dan jq (opsional). Tanpa python3, safety-check hanya memakai
  aturan teks sederhana dan db-guard menolak setiap panggilan ke tool SQL produksi (tool MCP lain
  tetap lolos).
- **Hook membaca teks perintah.** Skrip yang ditulis Claude lalu dijalankan akan dieksekusi, bukan
  dibaca. Nyalakan sandbox Bash untuk lapisan yang ditegakkan sistem operasi.
- **Tidak ada sakelar per hook.** Claude Code menyalakan atau mematikan plugin secara utuh;
  pengaturan hanya mempersempit aturan tertentu.
- **Satu stack utama per repo.** Setup menolak plugin stack utama kedua di repo yang sama.

## Contoh jadi: repo template

Empat repo template menunjukkan tampilan repo dengan konfigurasi yang sama, diterapkan sebagai file
biasa (termasuk hook, tanpa plugin). Keempatnya juga berguna sebagai contoh jadi dari hasil setup:

| Repo template | Plugin padanannya |
| --- | --- |
| [fe-agent-config](https://github.com/adhibuchori/fe-agent-config) | agent-fe-nextjs |
| [be-agent-config](https://github.com/adhibuchori/be-agent-config) | agent-be-hono |
| [ai-agent-config](https://github.com/adhibuchori/ai-agent-config) | agent-ai-fastapi |
| [docs-agent-config](https://github.com/adhibuchori/docs-agent-config) | agent-docs-nextra |

Jangan pakai keduanya untuk satu repo: repo yang disalin dari template sudah memasang hook di
`.claude/settings.json`, dan plugin akan menjalankannya dua kali. `/<plugin>:sync --check`
melaporkannya sebagai `double-wired` (exit 4); hapus entri itu dari `.claude/settings.json` untuk
beralih ke plugin.

## Upgrade dan uninstall

**Upgrade.**

```bash
claude plugin marketplace update agent-config-kit
claude plugin update agent-fe-nextjs@agent-config-kit   # dan agent-core@agent-config-kit
```

Mulai ulang Claude Code, lalu jalankan `/agent-fe-nextjs:sync` di setiap repo: perintah itu
menunjukkan apa yang berubah dan menulis setelah **go**. Baca [CHANGELOG.md](CHANGELOG.md) lebih
dulu; perubahan yang menuntut tindakan Anda punya baris **Breaking:**. Pembaruan baru sampai ke Anda
jika versi plugin dinaikkan.

**Kembali ke versi sebelumnya.** Setiap file yang ditulis setup dan sync ada di riwayat git Anda,
jadi `git revert` atau `git checkout <commit> -- <paths>` membatalkan sebuah sync. Marketplace
menyajikan versi terbaru setiap plugin; untuk bertahan di versi lama, tambahkan marketplace dari
checkout lokal tag-nya (`claude plugin marketplace add` menerima path lokal):

```bash
git clone --branch agent-core--v1.0.0 https://github.com/adhibuchori/agent-config-kit.git
claude plugin marketplace remove agent-config-kit
claude plugin marketplace add ./agent-config-kit
```

**Uninstall.**

1. Di setiap repo, hapus apa yang dipasang setup: `git rm .claude/agent-config-kit.lock`, lalu file
   yang tercantum di `files` pada lock (blok terkelola di `CLAUDE.md` dan `.gitignore` berada di
   antara penanda `agent-config-kit`). Hook tetap menjaga repo yang pernah ikut serta, dengan atau
   tanpa lock, sampai langkah 2 menghapus pluginnya.
2. Hapus plugin-pluginnya:

   ```bash
   claude plugin uninstall agent-fe-nextjs@agent-config-kit
   claude plugin prune                      # menghapus agent-core jika ia hanya dependensi
   claude plugin marketplace remove agent-config-kit
   ```

## Penomoran versi

- Setiap plugin punya versi sendiri di `plugin.json`-nya (SemVer). Rilis diberi tag
  `<plugin>--vX.Y.Z`, format yang dibuat `claude plugin tag`.
- Reusable workflow dirilis sebagai `vX.Y.Z` (immutable) dengan tag `v1` yang berpindah. Menghapus
  input atau mengubah default berarti versi mayor.
- [CHANGELOG.md](CHANGELOG.md) mengikuti Keep a Changelog, dengan satu bagian per plugin di setiap
  rilis. Cara membuat rilis: [RELEASING.md](RELEASING.md).

## FAQ dan pemecahan masalah

<details>
<summary><strong>Hook memblokir sesuatu yang sah. Lalu bagaimana?</strong></summary>

Claude mengutip baris `BLOCKED:` dari hook, yang menjelaskan alasannya dan apa yang sebaiknya
dilakukan; biasanya jalan yang lebih aman itu berhasil. Jika perintahnya memang benar, jalankan
sendiri dengan `!` di depannya. Untuk melihat persis apa keputusan hook, kirim panggilan yang sama
ke hook itu (halaman tiap hook punya satu barisnya). Jika sebuah aturan terlalu luas untuk repo
Anda, persempit di `.claude/agent-config.json`; jika aturannya keliru, buka issue **Hook bug**
beserta perintahnya.

</details>

<details>
<summary><strong>Hook tidak melakukan apa-apa di repo saya.</strong></summary>

Repo belum ikut serta. Jalankan `/<plugin>:setup` dan commit `.claude/agent-config-kit.lock` (atau
buat `.claude/agent-config.json`, walau hanya `{}`). Periksa juga bahwa plugin menyala:
`claude plugin list`.

</details>

<details>
<summary><strong>Tool SQL produksi ditolak dengan "db-guard reads SQL with python3".</strong></summary>

python3 tidak ada. db-guard gagal tertutup pada tool SQL-nya (`dbWriteGuard.toolPattern`).
Matcher-nya `mcp__.*`, tetapi panggilan ke tool MCP lain tetap lolos: jq membaca namanya dan bash
menyingkirkannya lebih dulu. `toolPattern` yang memakai lebih dari nama biasa, `|`, dan `( )`
membutuhkan python3 untuk setiap panggilan MCP. Pasang python3 3.8 atau lebih baru.

</details>

<details>
<summary><strong>Apakah berjalan dengan bash 3.2 bawaan macOS?</strong></summary>

Ya. Setiap skrip ditulis untuk bash 3.2 dan diuji dengan `/bin/bash` di macOS pada CI. macOS tidak
punya perintah `timeout`; hook menghentikan pekerjaan yang lambat sendiri.

</details>

<details>
<summary><strong>jq atau python3 tidak ada.</strong></summary>

jq opsional. python3 tidak: tanpanya, safety-check hanya menyisakan aturan teks sederhana, db-guard
menolak tool SQL produksi, dan setup serta sync tidak bisa berjalan (`agent-setup` mengatakan
"python3 is required").

</details>

<details>
<summary><strong>Saya sudah menjalankan unlock tapi Claude masih ditolak.</strong></summary>

- Pastikan kuncinya terbuka: `! bun unlock status`.
- Kuncinya sudah kedaluwarsa (20 menit untuk `env`, 15 untuk `db`); jalankan lagi.
- `.claude/state/` harus di-gitignore; `set.sh` menolak berjalan sebelum itu (setup menambahkannya).
- Di sesi latar belakang dengan `allowUnsandboxedCommands: false`, atau di Linux dengan
  `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` terpasang, perintah `!` Anda berjalan di dalam sandbox, yang
  menolak penulisannya: jalankan `unlock` di terminal Anda sendiri.
- `cat .env` langsung tetap ditolak walau sedang terbuka; unlock membuka `set.sh`, bukan shell.

</details>

<details>
<summary><strong>Setiap hook sepertinya berjalan dua kali.</strong></summary>

Double wiring: `.claude/settings.json` Anda memasang skrip hook kit (repo template melakukannya) dan
plugin juga menjalankannya. `/<plugin>:sync --check` keluar dengan kode 4 dan menyebutkan entrinya;
hapus entri itu.

</details>

<details>
<summary><strong>Setup mengatakan "agent-setup: command not found".</strong></summary>

agent-core tidak menyala di sesi ini, atau Anda sedang memakai claude.ai atau Cowork. Jalankan
`claude plugin list`, nyalakan agent-core, lalu mulai ulang Claude Code.

</details>

<details>
<summary><strong>Setup mengatakan pemanggil quality gate "not installed".</strong></summary>

Rilis itu masih mem-pin reusable workflow ke placeholder berisi nol, sehingga pemanggilnya akan
menggagalkan setiap pull request. Setup sengaja menahannya, dan `sync --check` mencantumkannya
sebagai `held` (bukan pergeseran). Setelah rilis plugin berikutnya mem-pin commit sungguhan,
`/<plugin>:sync` memasangnya. Untuk memakai gate sebelum itu, tulis pemanggilnya sendiri dengan SHA
sungguhan dari rilis repositori ini, seperti di [CI](#ci-workflow-yang-dapat-dipakai-ulang).

</details>

<details>
<summary><strong>Apakah setup akan menimpa CLAUDE.md atau settings saya?</strong></summary>

Tidak. Setup menambahkan satu blok terkelola ke `CLAUDE.md`, menggabungkan `.claude/settings.json`
secara aditif (nilai Anda yang menang dan dilaporkan sebagai `conflict`), hanya menambahkan script
`package.json` yang belum ada, dan membiarkan setiap file yang sudah ada. Draf menunjukkan semua ini
sebelum apa pun ditulis.

</details>

## Peta jalan dan di luar cakupan

Yang direncanakan, kira-kira berurutan. Setiap butir menjadi issue sebelum dikerjakan; beri komentar
di sana untuk membantu.

- **Pemanggil yang sudah di-pin di rilis lanjutan pertama**, sehingga setup memasang gate CI sejak
  hari pertama.
- **Lebih banyak stack** dengan pola yang sama: library Node atau Python biasa.
- **Label siklus hidup** untuk plugin (experimental, stable, deprecated) di daftar marketplace.
- **Halaman dokumentasi untuk repo template**, supaya pengguna template menemukan halaman per
  komponen yang sama.
- **Pemeriksaan beban tambahan yang diukur di CI**, supaya hook yang melambat menggagalkan pull
  request yang membuatnya lambat.

Yang tidak direncanakan, beserta alasannya: [.out-of-scope/](.out-of-scope/README.md), misalnya
guard yang membaca izin dari chat, CI terjadwal, atau akses jaringan di hook.

## Kontribusi, keamanan, dan lisensi

- [CONTRIBUTING.md](CONTRIBUTING.md): menjalankan gate secara lokal, tes, gaya penulisan.
- [SECURITY.md](SECURITY.md): laporkan kerentanan secara privat; cara melewati hook termasuk.
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md): Contributor Covenant 3.0.
- [CONTEXT.md](CONTEXT.md): glosarium; setiap istilah di sini punya satu arti.
- [docs/adr/](docs/adr/0001-plugins-cannot-carry-permissions.md): alasan di balik keputusan yang sulit dibalik;
  [ADR 0006](docs/adr/0006-design-choices.md) merangkum pilihan-pilihan kecil di balik guard, izin,
  perintah, dan template, masing-masing dengan alasannya.
- [.out-of-scope/](.out-of-scope/README.md): hal yang sengaja tidak dikerjakan kit ini.
- Lisensi: [MIT](LICENSE), kecuali satu skill hasil adaptasi.
  `plugins/agent-fe-nextjs/skills/react-doctor/` tetap memakai Modified MIT License milik Million
  Software ([LICENSE-nya](plugins/agent-fe-nextjs/skills/react-doctor/LICENSE)): memakai berkas itu
  sebagai data pelatihan atau evaluasi model AI, atau sebagai masukan pipeline yang melatihnya, dan
  menjualnya sebagai layanan berbayar atau hosted, membutuhkan izin tertulis dari vendornya. Karena
  itu agent-fe-nextjs mendeklarasikan `MIT AND LicenseRef-Million-Modified-MIT`.

Dokumen lain di repo ini (halaman komponen, glosarium, ADR, kebijakan) ditulis dalam bahasa Inggris.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/mascot-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/mascot-light.svg">
    <img src="docs/assets/mascot-light.svg" width="120" alt="Landak bulat yang ramah dengan duri indigo lembut dan pipi merah muda, memegang perisai kecil bertanda centang.">
  </picture>
</p>
