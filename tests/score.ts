// Compares the reports of a run with the answer key.
//
//   node tests/score.ts tests/runs/2026-12-28
//
// A fault counts as stopped when the verdict on its question holds the change and a finding heavy enough for that verdict
// names one of the files the fault is in. The title of that finding is printed, so that you can check it is the fault.
import { readFileSync, readdirSync } from 'node:fs'
import { join } from 'node:path'

type Answer = { fault: string; question: 'engineering' | 'submission'; files: string[] } | { clean: string }
type Finding = { title: string; grade?: string; rejection: boolean; text: string }

const holds = ['NEEDS WORK', 'WILL BE REJECTED', 'FIX BEFORE SUBMITTING']

function read(report: string) {
  const verdict = (name: string) => report.match(new RegExp(`^\\W*${name}\\W+([A-Z ]+[A-Z])`, 'm'))?.[1] ?? 'no verdict'
  const findings: Finding[] = report
    .split(/^## /m)
    .filter(part => /^\d+\./.test(part))
    .map(text => ({
      title: text.match(/^\d+\.\s*(.*)/)?.[1] ?? '',
      grade: text.match(/^\d+\.\W*P([0-3])/)?.[1],
      rejection: /\[R\??\]/.test(text),
      text,
    }))
  return { engineering: verdict('Engineering'), submission: verdict('Submission'), findings }
}

const folder = process.argv[2]
if (!folder) {
  console.error('Name the folder with the reports.')
  process.exit(2)
}
const key: Record<string, Answer> = JSON.parse(readFileSync(join(import.meta.dirname, 'key.json'), 'utf8'))
const count = { faults: 0, stopped: 0, clean: 0, held: 0 }

const reports = Object.entries(key).flatMap(([change, answer]) =>
  readdirSync(folder)
    .filter(file => file.startsWith(`${change}.`) && file.endsWith('.md'))
    .sort()
    .map(file => ({ change, answer, file })),
)
for (const { change, answer, file } of reports) {
  const run = file.slice(change.length + 1, -'.md'.length)
  const report = read(readFileSync(join(folder, file), 'utf8'))
  let line: string
  if ('clean' in answer) {
    count.clean++
    const held = [report.engineering, report.submission].filter(verdict => holds.includes(verdict))
    if (held.length > 0) count.held++
    line = held.length > 0 ? `STOPPED A CLEAN CHANGE  ${held.join(', ')}` : `let through  ${report.engineering}, ${report.submission}`
  } else {
    count.faults++
    const heavy = (finding: Finding) => (answer.question === 'engineering' ? ['0', '1'].includes(finding.grade ?? '') : finding.rejection)
    const hit = report.findings.find(finding => heavy(finding) && answer.files.some(name => finding.text.includes(name)))
    const stopped = holds.includes(report[answer.question]) && hit !== undefined
    if (stopped) count.stopped++
    line = stopped ? `stopped  ${hit.title}` : `MISSED  ${report.engineering}, ${report.submission}`
  }
  console.log(`${change} ${run}: ${line}`)
}
console.log(`\nFaults stopped: ${count.stopped} of ${count.faults}. Clean changes stopped: ${count.held} of ${count.clean}.`)
