import React, { useEffect, useState } from "react";
import { Bot, Loader2, Send, User } from "lucide-react";
import { AlertBanner } from "../../components/AlertBanner";
import { LoadingSpinner } from "../../components/LoadingSpinner";
import { apiClient, extractApiError } from "../../services/api";
import type { MentorMessage } from "../../types";

const SUGGESTED_QUESTIONS = [
  "How should I approach my current milestone tasks?",
  "Explain the architecture and database flow for this project.",
  "What blockers or risks should I watch out for this week?",
  "Recommend learning resources for my skill gaps.",
];

export const MentorChatPanel: React.FC<{ projectId: string; projectTitle: string }> = ({
  projectId,
  projectTitle,
}) => {
  const [conversationId, setConversationId] = useState<string | null>(null);
  const [messages, setMessages] = useState<MentorMessage[]>([]);
  const [input, setInput] = useState("");
  const [loading, setLoading] = useState(true);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    setLoading(true);
    setError(null);
    apiClient
      .get<{
        active_conversation: { id: string } | null;
        messages: MentorMessage[];
      }>(`/api/mentor/conversations/${projectId}`)
      .then(({ data }) => {
        if (!active) return;
        setConversationId(data.active_conversation?.id || null);
        setMessages(data.messages || []);
      })
      .catch((err) => {
        if (active) setError(extractApiError(err));
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [projectId]);

  const sendMessage = async (textOverride?: string) => {
    const content = (textOverride ?? input).trim();
    if (!content || sending) return;

    setError(null);
    if (!textOverride) setInput("");
    setSending(true);

    try {
      const { data } = await apiClient.post<{
        conversation: { id: string };
        student_message: MentorMessage;
        mentor_message: MentorMessage;
      }>("/api/mentor/chat", {
        project_id: projectId,
        conversation_id: conversationId,
        message: content,
      });
      setConversationId(data.conversation.id);
      setMessages((prev) => [...prev, data.student_message, data.mentor_message]);
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSending(false);
    }
  };

  if (loading) return <LoadingSpinner label="Loading private mentor session..." />;

  return (
    <div className="flex flex-col rounded-2xl border border-brand-border bg-white">
      <div className="border-b border-brand-border px-5 py-4">
        <div className="flex items-center justify-between">
          <div>
            <h3 className="text-base font-bold text-brand-navy">AI Project Mentor</h3>
            <p className="text-xs text-brand-muted">
              Private Gemini mentor grounded strictly in <span className="font-semibold">{projectTitle}</span>
            </p>
          </div>
          <span className="rounded-full bg-emerald-50 px-3 py-1 text-xs font-semibold text-emerald-700">
            Context-Aware &amp; Private
          </span>
        </div>
      </div>

      {error && (
        <div className="p-4">
          <AlertBanner variant="error" message={error} />
        </div>
      )}

      <div className="max-h-[460px] min-h-[300px] flex-1 space-y-4 overflow-y-auto p-5">
        {messages.length === 0 ? (
          <div className="space-y-4">
            <p className="text-sm text-brand-muted">
              Ask any technical, architectural, debugging, or milestone question about your project.
            </p>
            <div className="flex flex-wrap gap-2">
              {SUGGESTED_QUESTIONS.map((q) => (
                <button
                  key={q}
                  type="button"
                  onClick={() => sendMessage(q)}
                  className="rounded-xl border border-brand-border bg-brand-bg px-3 py-2 text-left text-xs font-medium text-brand-navy hover:border-brand-primary"
                >
                  {q}
                </button>
              ))}
            </div>
          </div>
        ) : (
          messages.map((msg) => {
            const isStudent = msg.sender === "student";
            return (
              <div
                key={msg.id}
                className={`flex gap-3 ${isStudent ? "justify-end" : "justify-start"}`}
              >
                {!isStudent && (
                  <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-brand-primaryLight text-brand-primary">
                    <Bot className="h-4 w-4" />
                  </div>
                )}
                <div
                  className={`max-w-[82%] rounded-2xl px-4 py-3 text-sm leading-relaxed ${
                    isStudent
                      ? "bg-brand-primary text-white"
                      : "border border-brand-border bg-brand-bg text-brand-text"
                  }`}
                >
                  <p className="whitespace-pre-wrap">{msg.content}</p>

                  {!isStudent && msg.structured_guidance && (
                    <div className="mt-3 space-y-2 border-t border-brand-border pt-2.5 text-xs">
                      {msg.structured_guidance.suggested_steps?.length > 0 && (
                        <div>
                          <p className="font-bold text-brand-navy">Suggested Steps:</p>
                          <ul className="mt-1 list-disc pl-4 text-brand-muted">
                            {msg.structured_guidance.suggested_steps.map((s) => (
                              <li key={s}>{s}</li>
                            ))}
                          </ul>
                        </div>
                      )}
                      {msg.structured_guidance.learning_resources?.length > 0 && (
                        <div>
                          <p className="font-bold text-brand-navy">Learning Resources:</p>
                          <ul className="mt-1 list-disc pl-4 text-brand-muted">
                            {msg.structured_guidance.learning_resources.map((r) => (
                              <li key={r}>{r}</li>
                            ))}
                          </ul>
                        </div>
                      )}
                      {msg.structured_guidance.timeline_alignment_note && (
                        <p className="italic text-brand-primary">
                          Timeline note: {msg.structured_guidance.timeline_alignment_note}
                        </p>
                      )}
                    </div>
                  )}
                </div>
                {isStudent && (
                  <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-brand-navy text-white">
                    <User className="h-4 w-4" />
                  </div>
                )}
              </div>
            );
          })
        )}
      </div>

      <form
        onSubmit={(e) => {
          e.preventDefault();
          sendMessage();
        }}
        className="flex items-center gap-2 border-t border-brand-border p-4"
      >
        <input
          type="text"
          value={input}
          onChange={(e) => setInput(e.target.value)}
          placeholder="Ask your AI mentor about architecture, bugs, or milestones..."
          className="flex-1 rounded-xl border border-brand-border bg-brand-bg px-4 py-2.5 text-sm outline-none focus:border-brand-primary"
          disabled={sending}
        />
        <button
          type="submit"
          disabled={sending || !input.trim()}
          className="inline-flex items-center gap-2 rounded-xl bg-brand-navy px-4 py-2.5 text-sm font-semibold text-white hover:bg-brand-primary disabled:opacity-50"
        >
          {sending ? <Loader2 className="h-4 w-4 animate-spin" /> : <Send className="h-4 w-4" />}
          Send
        </button>
      </form>
    </div>
  );
};
