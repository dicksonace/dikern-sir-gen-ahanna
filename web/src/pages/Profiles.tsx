import { useEffect, useState } from 'react'
import { api, type TeacherProfile, roleLabel } from '../api'
import { Badge, DataTable, FilterPills, Pager, StatCard, statusTone, Toolbar, useTable } from '../ui'
import { FilePreview, PageFrame, useDeskLoad, useFilePreview } from './Desk'

const statusLabel: Record<string, string> = {
  pending: 'Waiting',
  approved: 'Approved',
  rejected: 'Not approved',
}

type CatalogSubject = { id: number; name: string; slug: string }
type CatalogTrack = { name: string; slug: string; kind: string; subjects: CatalogSubject[] }

function matchProfile(row: TeacherProfile, q: string) {
  const person = row.user
  return `${person?.name ?? ''} ${person?.email ?? ''} ${person?.phone ?? ''} ${person?.role ?? ''} ${row.bio ?? ''} ${row.subjects?.map((subject) => subject.name).join(' ') ?? ''}`.toLowerCase().includes(q)
}

export function ProfilesPage() {
  const { data: profiles, error, setError, load } = useDeskLoad<TeacherProfile[]>('/admin/profiles', [])
  const files = useFilePreview()
  const [status, setStatus] = useState('all')
  const [tracks, setTracks] = useState<CatalogTrack[]>([])
  const [areas, setAreas] = useState<CatalogSubject[]>([])
  const [openId, setOpenId] = useState<number | null>(null)
  const [draft, setDraft] = useState<number[]>([])
  const [busyId, setBusyId] = useState<string | null>(null)
  const filtered = profiles.filter((row) => (status === 'all' ? true : row.status === status))
  const table = useTable(filtered, matchProfile)

  useEffect(() => {
    void Promise.all([
      api<CatalogTrack[]>('/tracks?division=tutor'),
      api<CatalogSubject[]>('/subjects?division=law'),
    ]).then(([nextTracks, nextAreas]) => {
      setTracks(nextTracks)
      setAreas(nextAreas)
    }).catch(() => undefined)
  }, [])

  function groupsFor(profile: TeacherProfile) {
    return profile.user?.division === 'law'
      ? [{ label: 'Practice areas', subjects: areas }]
      : tracks.map((track) => ({ label: track.name, subjects: track.subjects ?? [] })).filter((group) => group.subjects.length > 0)
  }

  function startEdit(profile: TeacherProfile) {
    setOpenId(profile.id)
    setDraft(profile.subjects?.map((subject) => subject.id) ?? [])
  }

  async function saveSubjects(profile: TeacherProfile) {
    if (draft.length === 0) {
      setError(profile.user?.division === 'law' ? 'Keep at least one practice area.' : 'Keep at least one subject.')
      return
    }
    setBusyId(`sub-${profile.id}`)
    setError('')
    try {
      await api(`/admin/profiles/${profile.id}/subjects`, {
        method: 'PUT',
        body: JSON.stringify({ subject_ids: draft }),
      })
      setOpenId(null)
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not save subjects.')
    } finally {
      setBusyId(null)
    }
  }

  async function askNewId(userId: number) {
    setBusyId(`id-${userId}`)
    setError('')
    try {
      await api('/admin/kyc/request-new', { method: 'POST', body: JSON.stringify({ user_id: userId }) })
      await load()
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : 'Could not ask for a new identity document.')
    } finally {
      setBusyId(null)
    }
  }

  return (
    <PageFrame
      eyebrow="People"
      title="Teacher profiles"
      note="Edit the subjects a person teaches so students can find them. One approved identity document is enough; ask for a new one only if they contacted you."
      error={error || files.error}
      action={
        <button type="button" onClick={() => void load()} className="rounded-xl border border-line px-3 py-2 text-sm font-semibold">
          Refresh
        </button>
      }
    >
      <div className="mb-6 grid gap-3 sm:grid-cols-4">
        <StatCard label="Waiting" value={profiles.filter((row) => row.status === 'pending').length} />
        <StatCard label="Approved" value={profiles.filter((row) => row.status === 'approved').length} />
        <StatCard label="Learning" value={profiles.filter((row) => row.user?.division !== 'law').length} />
        <StatCard label="Law" value={profiles.filter((row) => row.user?.division === 'law').length} />
      </div>
      <Toolbar q={table.q} onSearch={(value) => { table.setQ(value); table.setPage(1) }} placeholder="Search name, email, or subject">
        <FilterPills
          value={status}
          onChange={(id) => { setStatus(id); table.setPage(1) }}
          options={[
            { id: 'all', label: 'All' },
            { id: 'pending', label: 'Waiting' },
            { id: 'approved', label: 'Approved' },
            { id: 'rejected', label: 'Not approved' },
          ]}
        />
      </Toolbar>
      <DataTable columns={['Teacher', 'Role', 'Subjects', 'Identity', '']} empty={table.total === 0 ? 'No profiles match.' : undefined}>
        {table.rows.map((profile) => {
          const person = profile.user
          const identity = person?.identity_document
          const editing = openId === profile.id
          return (
            <tr key={profile.id} className="align-top">
              <td className="px-4 py-3">
                <p className="font-semibold">{person?.name ?? 'Unknown'}</p>
                <p className="text-muted">{person?.email}{person?.phone ? ` · ${person.phone}` : ''}</p>
                <p className="mt-1 line-clamp-2 text-muted">{profile.bio?.trim() || 'No about text yet.'}</p>
              </td>
              <td className="px-4 py-3">
                {person?.division === 'law' ? 'Law' : 'Learning'}
                <br />
                <span className="text-muted">{roleLabel[person?.role ?? ''] ?? person?.role}</span>
                <div className="mt-2">
                  <Badge tone={statusTone(profile.status)}>{statusLabel[profile.status] ?? profile.status}</Badge>
                </div>
              </td>
              <td className="px-4 py-3">
                {editing ? (
                  <div className="space-y-3">
                    {groupsFor(profile).map((group) => (
                      <div key={group.label}>
                        <p className="text-xs font-semibold text-muted">{group.label}</p>
                        <div className="mt-1 flex flex-wrap gap-2">
                          {group.subjects.map((subject) => {
                            const on = draft.includes(subject.id)
                            return (
                              <button
                                key={subject.id}
                                type="button"
                                onClick={() => setDraft((current) => (on ? current.filter((id) => id !== subject.id) : [...current, subject.id]))}
                                className={`rounded-full px-2.5 py-1 text-xs font-semibold ${on ? 'bg-teal text-white' : 'border border-line'}`}
                              >
                                {subject.name}
                              </button>
                            )
                          })}
                        </div>
                      </div>
                    ))}
                    <div className="flex gap-2">
                      <button type="button" disabled={busyId === `sub-${profile.id}`} onClick={() => void saveSubjects(profile)} className="rounded-lg bg-teal px-3 py-1.5 text-xs font-semibold text-white disabled:opacity-60">
                        Save subjects
                      </button>
                      <button type="button" onClick={() => setOpenId(null)} className="rounded-lg border border-line px-3 py-1.5 text-xs font-semibold">
                        Cancel
                      </button>
                    </div>
                  </div>
                ) : (
                  <div>
                    <p className="text-muted">{profile.subjects?.map((subject) => subject.name).join(', ') || 'None yet. Students cannot find this person by subject.'}</p>
                    <button type="button" onClick={() => startEdit(profile)} className="mt-2 rounded-lg border border-line px-3 py-1.5 text-xs font-semibold">
                      Edit subjects
                    </button>
                  </div>
                )}
              </td>
              <td className="px-4 py-3">
                {identity ? (
                  <div className="space-y-2">
                    <button type="button" onClick={() => void files.openPrivateFile(`/admin/kyc/${identity.id}/file`, person?.name ?? 'Identity document')} className="rounded-lg border border-line px-3 py-1.5 text-xs font-semibold">
                      {identity.status === 'approved' ? 'Open · approved' : identity.status === 'rejected' ? 'Open · ask again' : identity.status === 'open' ? 'Open · waiting for a new copy' : 'Open · waiting'}
                    </button>
                    {identity.status === 'approved' && person?.id ? (
                      <button type="button" disabled={busyId === `id-${person.id}`} onClick={() => void askNewId(person.id)} className="block rounded-lg border border-line px-3 py-1.5 text-xs font-semibold disabled:opacity-60">
                        Ask for a new ID
                      </button>
                    ) : null}
                  </div>
                ) : (
                  <span className="text-muted">None</span>
                )}
              </td>
              <td className="px-4 py-3 text-muted">{identity?.status === 'rejected' || identity?.status === 'open' ? identity.note : ''}</td>
            </tr>
          )
        })}
      </DataTable>
      <Pager page={table.page} pages={table.pages} total={table.total} pageSize={table.pageSize} onPage={table.setPage} />
      <FilePreview preview={files.preview} onClose={files.closePreview} />
    </PageFrame>
  )
}
