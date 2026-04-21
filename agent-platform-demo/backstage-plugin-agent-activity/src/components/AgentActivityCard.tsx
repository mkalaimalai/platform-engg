import React, { useEffect, useState } from 'react';
import { useApi } from '@backstage/core-plugin-api';
import { useEntity } from '@backstage/plugin-catalog-react';
import { paperclipApiRef, Ticket } from '../api/PaperclipApi';

export const AgentActivityPage: React.FC = () => {
  const api = useApi(paperclipApiRef);
  const { entity } = useEntity();
  const [tickets, setTickets] = useState<Ticket[] | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let cancelled = false;
    api
      .getTickets(entity.metadata.name)
      .then(data => { if (!cancelled) setTickets(data); })
      .catch(e => { if (!cancelled) setError(String(e)); });
    return () => { cancelled = true; };
  }, [api, entity.metadata.name]);

  if (error) return <div>Failed to load agent activity: {error}</div>;
  if (tickets === null) return <div>Loading agent activity…</div>;
  if (tickets.length === 0) return <div>No agent tickets for this service yet.</div>;

  return (
    <table>
      <thead>
        <tr>
          <th>Agent</th>
          <th>Status</th>
          <th>Title</th>
          <th>Updated</th>
        </tr>
      </thead>
      <tbody>
        {tickets.map(t => (
          <tr key={t.id}>
            <td>{t.agent}</td>
            <td>{t.status}</td>
            <td>{t.title}</td>
            <td>{t.updatedAt}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
};
