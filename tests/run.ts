// Sends the reviewer over the sample changes. Needs Claude Code, signed in, and Node 22.18 or newer.
//
//   node tests/run.ts 07                          one change, the report on the screen
//   node tests/run.ts all --runs 2 --out <folder> all twelve, the reports in a folder
//
// The app and the plugin are copied to a temporary folder first, so neither the answers nor the other changes are within reach.
import { execFileSync, spawn } from 'node:child_process'
import { cpSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { parseArgs } from 'node:util'

type Run = { change: string; run: number; model: string; effort: string; minutes: number; turns: number; dollars: number }

const tests = import.meta.dirname
const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    runs: { type: 'string', default: '1' },
    jobs: { type: 'string', default: '2' },
    model: { type: 'string', default: 'opus' },
    effort: { type: 'string', default: 'medium' },
    out: { type: 'string' },
  },
})

const changes = readdirSync(join(tests, 'changes'))
  .filter(file => positionals.includes('all') || positionals.some(number => file.startsWith(`${number}-`)))
  .sort()
if (changes.length === 0) {
  console.error('Name a change by its number, such as 07, or say all.')
  process.exit(2)
}

async function review(file: string, run: number): Promise<Run> {
  const folder = realpathSync(mkdtempSync(join(tmpdir(), 'review-')))
  const app = join(folder, 'app')
  const plugin = join(folder, 'plugin')
  cpSync(join(tests, 'app'), app, { recursive: true })
  cpSync(join(tests, '..', 'ios-senior-review'), plugin, { recursive: true })

  // What stands above the diff is the description of the pull request.
  const text = readFileSync(join(tests, 'changes', file), 'utf8')
  const start = text.indexOf('diff --git')
  const git = (args: string[], input?: string) =>
    execFileSync('git', ['-C', app, '-c', 'user.name=sample', '-c', 'user.email=sample@example.com', ...args], { input, encoding: 'utf8' }).trim()
  git(['init', '-q'])
  git(['add', '-A'])
  git(['commit', '-qm', 'Reading List 1.4'])
  git(['apply'], text.slice(start))

  // The brief of skills/review-ios/SKILL.md for uncommitted work.
  const brief = `Review the uncommitted change in this checkout, on top of ${git(['rev-parse', '--short', 'HEAD'])}.
Project: ${app}
Change: git diff HEAD, plus the new files from git ls-files --others --exclude-standard
For: ${text.slice(0, start).trim().replace(/\n+/g, ' ')}
Machine: reading only, no builds, compiles, lint, test runs or simulator
Mode: both`

  const answer = await claude(brief, plugin, app)
  const report = String(answer.result).replaceAll(`${app}/`, '').replaceAll(`${plugin}/`, '')
  rmSync(folder, { recursive: true })

  const name = file.replace('.diff', '')
  if (values.out) writeFileSync(join(values.out, `${name}.${run}.md`), `${report.trim()}\n`)
  else console.log(report)
  return {
    change: name,
    run,
    model: values.model,
    effort: values.effort,
    minutes: Math.round(answer.duration_ms / 6000) / 10,
    turns: answer.num_turns,
    dollars: Math.round(answer.total_cost_usd * 100) / 100,
  }
}

function claude(brief: string, plugin: string, cwd: string): Promise<{ result: string; duration_ms: number; num_turns: number; total_cost_usd: number }> {
  const args = [
    '-p', brief,
    '--agent', 'ios-code-review:senior-ios-reviewer',
    '--plugin-dir', plugin,
    '--add-dir', plugin,
    '--model', values.model,
    '--effort', values.effort,
    '--allowedTools', 'Read,Grep,Glob,Bash,WebFetch,WebSearch',
    // Leaves out your own settings, instructions and servers, so that everybody measures the same thing.
    '--setting-sources', 'project',
    '--strict-mcp-config',
    '--output-format', 'json',
  ]
  return new Promise((resolve, reject) => {
    const child = spawn('claude', args, { cwd, stdio: ['ignore', 'pipe', 'inherit'] })
    let output = ''
    child.stdout.on('data', data => (output += data))
    child.on('error', reject)
    child.on('close', code => {
      if (code !== 0) return reject(new Error(`claude ended with ${code}: ${output.slice(0, 400)}`))
      const answer = JSON.parse(output)
      answer.is_error ? reject(new Error(String(answer.result))) : resolve(answer)
    })
  })
}

if (values.out) mkdirSync(values.out, { recursive: true })
const waiting = changes.flatMap(file => Array.from({ length: Number(values.runs) }, (_, i) => ({ file, run: i + 1 })))
const done: Run[] = []
async function worker() {
  for (let job = waiting.shift(); job; job = waiting.shift()) {
    const result = await review(job.file, job.run)
    done.push(result)
    console.error(`${result.change} run ${result.run}: ${result.minutes} min, ${result.turns} turns`)
  }
}
await Promise.all(Array.from({ length: Number(values.jobs) }, worker))
if (values.out) {
  done.sort((a, b) => a.change.localeCompare(b.change) || a.run - b.run)
  writeFileSync(join(values.out, 'runs.json'), `[\n${done.map(run => `  ${JSON.stringify(run)}`).join(',\n')}\n]\n`)
}
