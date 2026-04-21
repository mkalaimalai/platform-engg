import { createApiRef } from '@backstage/core-plugin-api';

export interface Ticket {
  id: string;
  agent: string;
  status: string;
  title: string;
  updatedAt: string;
}

export interface PaperclipApi {
  getTickets(serviceName: string): Promise<Ticket[]>;
}

export const paperclipApiRef = createApiRef<PaperclipApi>({
  id: 'plugin.platform.paperclip',
});

export class PaperclipApiClient implements PaperclipApi {
  constructor(
    private readonly baseUrl: string,
    private readonly companyId: string,
  ) {}

  async getTickets(serviceName: string): Promise<Ticket[]> {
    const url = `${this.baseUrl}/api/companies/${this.companyId}/issues?service=${encodeURIComponent(
      serviceName,
    )}`;
    const res = await fetch(url);
    if (!res.ok) {
      throw new Error(`Paperclip responded ${res.status}`);
    }
    const data = (await res.json()) as any[];
    return data.map(d => ({
      id: String(d.id),
      agent: String(d.assignee ?? d.agent ?? 'unknown'),
      status: String(d.status ?? 'unknown'),
      title: String(d.title ?? ''),
      updatedAt: String(d.updatedAt ?? d.updated_at ?? ''),
    }));
  }
}
