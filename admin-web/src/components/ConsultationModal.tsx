import { useEffect, useMemo, useRef, useState, type CSSProperties } from 'react';
import {
  useInfiniteQuery,
  useMutation,
  useQueryClient,
} from '@tanstack/react-query';
import {
  CalendarClock,
  Check,
  CheckCheck,
  ImagePlus,
  Loader2,
  MessageSquare,
  Mic,
  Pause,
  Play,
  RotateCcw,
  Send,
  Square,
  Trash2,
  X,
  XCircle,
} from 'lucide-react';
import { Modal } from './Modal';
import { StatusPill } from './StatusPill';
import { useToast } from './Toast';
import {
  CONSULTATION_MESSAGE_PAGE_SIZE,
  fetchConsultationMessages,
  getChatMediaUrl,
  markConsultationRead,
  sendConsultationMedia,
  sendConsultationMessage,
  updateConsultationStatus,
} from '../lib/api';
import {
  CONSULTATION_STATUS_META,
  type PillTone,
} from '../lib/constants';
import { formatRelative, initials } from '../lib/format';
import { supabase } from '../lib/supabase';
import type {
  Consultation,
  ConsultationMessage,
  ConsultationStatus,
} from '../lib/types';

const QUICK_REPLIES = [
  'أهلاً بك، تم استلام استشارتك وسأراجع التفاصيل الآن.',
  'هل يمكنك توضيح الجرعة الحالية أو الأدوية التي تستخدمها؟',
  'أنصحك بمراجعة أقرب فرع مع إحضار الوصفة الطبية.',
  'تمت متابعة حالتك، ونتمنى لك الشفاء العاجل.',
];

const MAX_VOICE_SECONDS = 120;
const MAX_VOICE_BYTES = 14 * 1024 * 1024;

interface ConsultationModalProps {
  consultation: Consultation | null;
  onClose: () => void;
}

export function ConsultationModal({
  consultation,
  onClose,
}: ConsultationModalProps) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [draft, setDraft] = useState('');
  const [mediaUrls, setMediaUrls] = useState<Record<string, string>>({});
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
  const [otherTyping, setOtherTyping] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [recording, setRecording] = useState(false);
  const [recordSeconds, setRecordSeconds] = useState(0);

  const endRef = useRef<HTMLDivElement>(null);
  const suppressScrollRef = useRef(false);
  const fileInputRef = useRef<HTMLInputElement>(null);
  const channelRef = useRef<ReturnType<typeof supabase.channel> | null>(null);
  const typingClearRef = useRef<number | null>(null);
  const typingThrottleRef = useRef<number | null>(null);
  const recorderRef = useRef<MediaRecorder | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const recordStartedAtRef = useRef(0);
  const cancelRecordingRef = useRef(false);
  const recordTimerRef = useRef<number | null>(null);

  const open = consultation !== null;
  const consultationId = consultation?.id ?? 0;

  const messagesQuery = useInfiniteQuery({
    queryKey: ['consultation-messages', consultationId],
    queryFn: ({ pageParam }) =>
      fetchConsultationMessages(consultationId, pageParam),
    initialPageParam: undefined as string | undefined,
    getNextPageParam: (lastPage) =>
      lastPage.length === CONSULTATION_MESSAGE_PAGE_SIZE
        ? lastPage[0]?.created_at
        : undefined,
    enabled: open,
    refetchInterval: open ? 30_000 : false,
  });

  const messages = useMemo(() => {
    const pages = messagesQuery.data?.pages ?? [];
    return pages.slice().reverse().flat();
  }, [messagesQuery.data]);

  useEffect(() => {
    setDraft('');
    setOtherTyping(false);
    setMediaUrls({});
    setPreviewUrl(null);
  }, [consultationId]);

  useEffect(() => {
    if (!open) return;
    if (suppressScrollRef.current) {
      suppressScrollRef.current = false;
      return;
    }
    endRef.current?.scrollIntoView({ block: 'end' });
  }, [open, messages.length, otherTyping]);

  // Realtime: الرسائل الجديدة وتحديثات المحادثة ومؤشر الكتابة.
  useEffect(() => {
    if (!open || !consultationId) return;
    const channel = supabase
      .channel(`chat-room-${consultationId}`)
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'consultation_messages',
          filter: `consultation_id=eq.${consultationId}`,
        },
        () => {
          void queryClient.invalidateQueries({
            queryKey: ['consultation-messages', consultationId],
          });
          void queryClient.invalidateQueries({ queryKey: ['consultations'] });
          void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
        },
      )
      .on(
        'postgres_changes',
        {
          event: 'UPDATE',
          schema: 'public',
          table: 'consultations',
          filter: `id=eq.${consultationId}`,
        },
        () => {
          void queryClient.invalidateQueries({ queryKey: ['consultations'] });
          void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
        },
      )
      .on('broadcast', { event: 'typing' }, (payload: unknown) => {
        const data =
          (payload as { payload?: { sender?: string } })?.payload ??
          (payload as { sender?: string });
        if (data?.sender !== 'user') return;
        setOtherTyping(true);
        if (typingClearRef.current) {
          window.clearTimeout(typingClearRef.current);
        }
        typingClearRef.current = window.setTimeout(
          () => setOtherTyping(false),
          3200,
        );
      })
      .subscribe();

    channelRef.current = channel;

    return () => {
      channelRef.current = null;
      if (typingClearRef.current) {
        window.clearTimeout(typingClearRef.current);
      }
      if (typingThrottleRef.current) {
        window.clearTimeout(typingThrottleRef.current);
      }
      void supabase.removeChannel(channel);
    };
  }, [open, consultationId, queryClient]);

  // فتح المحادثة يعني قراءة رسائل المريض.
  useEffect(() => {
    if (!open || !consultationId) return;
    void markConsultationRead(consultationId).then(() => {
      void queryClient.invalidateQueries({ queryKey: ['consultations'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    });
  }, [open, consultationId, messages.length, queryClient]);

  // روابط موقّعة خاصة لصور ورسائل المحادثة الصوتية.
  useEffect(() => {
    if (!open || messages.length === 0) return;
    let cancelled = false;
    const load = async () => {
      for (const message of messages) {
        const path = message.media_path;
        if (!path || mediaUrls[path]) continue;
        try {
          const url = await getChatMediaUrl(path);
          if (cancelled) return;
          setMediaUrls((previous) => ({ ...previous, [path]: url }));
        } catch {
          // يظهر زر إعادة التحميل عند فشل الرابط.
        }
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
    // mediaUrls مقصود استثناؤه: نضيف الروابط الجديدة فقط دون حلقة تحديث.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open, messages]);

  // تنظيف التسجيل عند إغلاق النافذة.
  useEffect(() => {
    if (open) return;
    stopRecording(true);
    setUploading(false);
    setRecording(false);
    setMediaUrls({});
    setPreviewUrl(null);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open]);

  const statusMutation = useMutation({
    mutationFn: (status: ConsultationStatus) =>
      updateConsultationStatus(consultationId, status),
    onSuccess: () => {
      toast.success('تم تحديث حالة المحادثة.');
      void queryClient.invalidateQueries({ queryKey: ['consultations'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error
          ? error.message
          : 'تعذّر تحديث حالة المحادثة.',
      );
    },
  });

  const sendMutation = useMutation({
    mutationFn: async (body: string) => {
      await sendConsultationMessage(consultationId, body);
      if (consultation?.status === 'pending') {
        await updateConsultationStatus(consultationId, 'accepted');
      }
    },
    onSuccess: () => {
      setDraft('');
      toast.success('تم إرسال الرد إلى المريض.');
      void queryClient.invalidateQueries({
        queryKey: ['consultation-messages', consultationId],
      });
      void queryClient.invalidateQueries({ queryKey: ['consultations'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر إرسال الرد.',
      );
    },
  });

  if (!consultation) return null;

  const meta = CONSULTATION_STATUS_META[consultation.status];
  const customer = consultation.customer;
  const busy = statusMutation.isPending;

  const sendTyping = () => {
    const channel = channelRef.current;
    if (!channel) return;
    if (typingThrottleRef.current) return;
    typingThrottleRef.current = window.setTimeout(() => {
      typingThrottleRef.current = null;
    }, 1800);
    void channel
      .send({
        type: 'broadcast',
        event: 'typing',
        payload: { sender: 'pharmacist' },
      })
      .catch(() => undefined);
  };

  const uploadFile = async (
    file: File,
    kind: 'image' | 'audio',
    durationMs?: number,
  ) => {
    setUploading(true);
    try {
      await sendConsultationMedia(consultationId, file, kind, durationMs);
      if (consultation.status === 'pending') {
        await updateConsultationStatus(consultationId, 'accepted');
      }
      await queryClient.invalidateQueries({
        queryKey: ['consultation-messages', consultationId],
      });
      void queryClient.invalidateQueries({ queryKey: ['consultations'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
      toast.success(
        kind === 'image' ? 'تم إرسال الصورة.' : 'تم إرسال الرسالة الصوتية.',
      );
    } catch (error) {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر إرسال المرفق.',
      );
    } finally {
      setUploading(false);
    }
  };

  const reloadMedia = async (path: string) => {
    try {
      const url = await getChatMediaUrl(path);
      setMediaUrls((previous) => ({ ...previous, [path]: url }));
    } catch {
      toast.error('تعذّر تحديث رابط الوسائط. حاول مرة أخرى.');
    }
  };

  const handleImage = (file: File | undefined) => {
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      toast.error('اختر صورة صالحة.');
      return;
    }
    void uploadFile(file, 'image');
  };

  const startRecording = async () => {
    if (recorderRef.current || uploading) return;
    try {
      if (!navigator.mediaDevices?.getUserMedia) {
        toast.error('المتصفح لا يدعم تسجيل الصوت.');
        return;
      }
      const stream = await navigator.mediaDevices.getUserMedia({
        audio: true,
      });
      const mimeType = MediaRecorder.isTypeSupported('audio/webm')
        ? 'audio/webm'
        : MediaRecorder.isTypeSupported('audio/mp4')
          ? 'audio/mp4'
          : '';
      const recorder = new MediaRecorder(
        stream,
        mimeType ? { mimeType } : undefined,
      );
      chunksRef.current = [];
      cancelRecordingRef.current = false;
      recordStartedAtRef.current = Date.now();
      recorder.ondataavailable = (event) => {
        if (event.data.size > 0) chunksRef.current.push(event.data);
      };
      recorder.onstop = () => {
        const duration = Date.now() - recordStartedAtRef.current;
        const blob = new Blob(chunksRef.current, {
          type: recorder.mimeType || 'audio/webm',
        });
        stream.getTracks().forEach((track) => track.stop());
        streamRef.current = null;
        recorderRef.current = null;
        setRecording(false);
        setRecordSeconds(0);
        if (recordTimerRef.current) {
          window.clearInterval(recordTimerRef.current);
          recordTimerRef.current = null;
        }
        if (cancelRecordingRef.current || blob.size === 0) return;
        if (blob.size > MAX_VOICE_BYTES) {
          toast.error('التسجيل كبير جداً. اجعله أقل من دقيقتين.');
          return;
        }
        const extension = blob.type.includes('mp4')
          ? 'm4a'
          : blob.type.includes('ogg')
            ? 'ogg'
            : 'webm';
        // إزالة معاملات codecs حتى يطابق نوع MIME المسموح في bucket.
        const baseType = (blob.type || 'audio/webm').split(';')[0];
        const file = new File(
          [blob],
          `voice-${Date.now()}.${extension}`,
          { type: baseType },
        );
        void uploadFile(file, 'audio', duration);
      };
      recorder.start();
      recorderRef.current = recorder;
      streamRef.current = stream;
      setRecording(true);
      setRecordSeconds(0);
      recordTimerRef.current = window.setInterval(() => {
        const elapsed = Math.floor(
          (Date.now() - recordStartedAtRef.current) / 1000,
        );
        setRecordSeconds(elapsed);
        if (elapsed >= MAX_VOICE_SECONDS) stopRecording(false);
      }, 1000);
    } catch {
      toast.error('تعذّر الوصول إلى الميكروفون. تحقق من إذن المتصفح.');
    }
  };

  function stopRecording(cancel = false) {
    cancelRecordingRef.current = cancel;
    if (recorderRef.current?.state === 'recording') {
      recorderRef.current.stop();
    } else {
      setRecording(false);
      setRecordSeconds(0);
      if (recordTimerRef.current) {
        window.clearInterval(recordTimerRef.current);
        recordTimerRef.current = null;
      }
    }
  }

  return (
    <Modal
      open={open}
      onClose={onClose}
      title={customer?.name || `محادثة #${consultation.id}`}
      subtitle={`${consultation.topic || 'محادثة صيدلانية'} · ${formatRelative(
        consultation.last_message_at || consultation.created_at,
      )}`}
      size="lg"
      footer={
        <div className="modal-footer-actions spread">
          <span className="footer-note">
            <MessageSquare size={14} />
            تحديث فوري للرسائل والصور والرسائل الصوتية
          </span>
          <button type="button" className="btn btn-ghost" onClick={onClose}>
            إغلاق
          </button>
        </div>
      }
    >
      <div className="consultation-detail">
        <div className="phase-detail-head">
          <div className="person-cell">
            <span className="avatar">
              {initials(customer?.name || 'مريض')}
            </span>
            <div className="person-info">
              <strong>{customer?.name || 'مريض'}</strong>
              <small>{customer?.email || '—'}</small>
              {customer?.phone ? <small>{customer.phone}</small> : null}
            </div>
          </div>
          <StatusPill label={meta.label} tone={meta.tone} />
        </div>

        <div className="status-actions">
          <span className="status-actions-label">إدارة المحادثة</span>
          <div className="status-actions-buttons">
            {consultation.status === 'pending' ? (
              <button
                type="button"
                className="btn btn-primary btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('accepted')}
              >
                {busy ? (
                  <Loader2 size={15} className="spin" />
                ) : (
                  <Check size={15} />
                )}
                قبول المحادثة
              </button>
            ) : null}

            {consultation.status === 'accepted' ? (
              <button
                type="button"
                className="btn btn-primary btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('completed')}
              >
                {busy ? (
                  <Loader2 size={15} className="spin" />
                ) : (
                  <CheckCheck size={15} />
                )}
                إكمال المحادثة
              </button>
            ) : null}

            {consultation.status === 'pending' ||
            consultation.status === 'accepted' ? (
              <button
                type="button"
                className="btn btn-danger-ghost btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('cancelled')}
              >
                <XCircle size={15} />
                إلغاء
              </button>
            ) : null}

            {consultation.status === 'completed' ||
            consultation.status === 'cancelled' ? (
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('pending')}
              >
                <CalendarClock size={15} />
                إعادة فتح
              </button>
            ) : null}
          </div>
          <span className={`detail-status tone-${toneClass(meta.tone)}`}>
            الحالة الحالية: {meta.label}
          </span>
        </div>

        <div className="chat-panel">
          <header className="chat-panel-head">
            <div>
              <h4>المحادثة</h4>
              <p>رسائل المريض وردودك تظهر فوراً داخل تطبيق العميل.</p>
            </div>
            <span className="count-pill">{messages.length}</span>
          </header>

          <div className="chat-messages">
            {messagesQuery.hasNextPage ? (
              <div className="chat-load-older">
                <button
                  type="button"
                  className="btn btn-ghost btn-sm"
                  disabled={messagesQuery.isFetchingNextPage}
                  onClick={() => {
                    suppressScrollRef.current = true;
                    void messagesQuery.fetchNextPage();
                  }}
                >
                  {messagesQuery.isFetchingNextPage ? (
                    <Loader2 size={14} className="spin" />
                  ) : null}
                  تحميل رسائل أقدم
                </button>
              </div>
            ) : null}
            {messagesQuery.isLoading ? (
              <div className="chat-state">
                <Loader2 size={20} className="spin" />
                جارٍ تحميل الرسائل…
              </div>
            ) : messages.length === 0 ? (
              <div className="chat-state">
                <MessageSquare size={22} />
                لا توجد رسائل بعد. اكتب أول رد للمريض.
              </div>
            ) : (
              messages.map((message) => (
                <MessageBubble
                  key={message.id}
                  message={message}
                  customerName={customer?.name || 'المريض'}
                  mediaUrl={
                    message.media_path
                      ? mediaUrls[message.media_path]
                      : undefined
                  }
                  onOpenImage={setPreviewUrl}
                  onReloadMedia={reloadMedia}
                />
              ))
            )}
            {otherTyping ? (
              <div className="chat-typing">
                <span />
                <span />
                <span />
                المريض يكتب الآن…
              </div>
            ) : null}
            <div ref={endRef} />
          </div>

          {messagesQuery.isError ? (
            <div className="inline-error">
              <p>
                {messagesQuery.error instanceof Error
                  ? messagesQuery.error.message
                  : 'تعذّر تحميل الرسائل.'}
              </p>
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                onClick={() => void messagesQuery.refetch()}
              >
                إعادة المحاولة
              </button>
            </div>
          ) : null}

          {uploading ? (
            <div className="chat-uploading">
              <Loader2 size={15} className="spin" />
              جارٍ رفع المرفق إلى المحادثة…
            </div>
          ) : null}

          <div className="chat-quick-replies">
            {QUICK_REPLIES.map((reply) => (
              <button
                key={reply}
                type="button"
                className="chip"
                onClick={() => setDraft(reply)}
              >
                {reply}
              </button>
            ))}
          </div>

          {recording ? (
            <div className="chat-recording">
              <span className="recording-dot" />
              <strong>جارٍ التسجيل 0:{String(recordSeconds).padStart(2, '0')}</strong>
              <div className="chat-recording-actions">
                <button
                  type="button"
                  className="btn btn-ghost btn-sm"
                  onClick={() => stopRecording(true)}
                >
                  <Trash2 size={15} />
                  إلغاء
                </button>
                <button
                  type="button"
                  className="btn btn-primary btn-sm"
                  onClick={() => stopRecording(false)}
                >
                  <Square size={14} />
                  إرسال التسجيل
                </button>
              </div>
            </div>
          ) : (
            <form
              className="chat-composer"
              onSubmit={(event) => {
                event.preventDefault();
                if (!draft.trim() || sendMutation.isPending || uploading) {
                  return;
                }
                sendMutation.mutate(draft.trim());
              }}
            >
              <input
                ref={fileInputRef}
                type="file"
                accept="image/*"
                hidden
                onChange={(event) => {
                  handleImage(event.target.files?.[0]);
                  event.target.value = '';
                }}
              />
              <button
                type="button"
                className="icon-button"
                title="إرسال صورة"
                aria-label="إرسال صورة"
                disabled={uploading}
                onClick={() => fileInputRef.current?.click()}
              >
                <ImagePlus size={19} />
              </button>
              <button
                type="button"
                className="icon-button"
                title="تسجيل رسالة صوتية"
                aria-label="تسجيل رسالة صوتية"
                onClick={() => void startRecording()}
              >
                <Mic size={19} />
              </button>
              <textarea
                className="input textarea chat-input"
                rows={2}
                value={draft}
                onChange={(event) => {
                  setDraft(event.target.value);
                  if (event.target.value.trim()) sendTyping();
                }}
                placeholder="اكتب ردك للمريض…"
              />
              <button
                type="submit"
                className="btn btn-primary"
                disabled={!draft.trim() || sendMutation.isPending || uploading}
              >
                {sendMutation.isPending ? (
                  <Loader2 size={17} className="spin" />
                ) : (
                  <Send size={17} />
                )}
                إرسال
              </button>
            </form>
          )}
        </div>
      </div>

      {previewUrl ? (
        <div
          className="chat-lightbox"
          role="button"
          tabIndex={0}
          onClick={() => setPreviewUrl(null)}
          onKeyDown={(event) => {
            if (event.key === 'Escape') setPreviewUrl(null);
          }}
        >
          <button
            type="button"
            className="chat-lightbox-close"
            onClick={() => setPreviewUrl(null)}
            aria-label="إغلاق الصورة"
          >
            <X size={20} />
          </button>
          <img src={previewUrl} alt="صورة مرفقة في المحادثة" />
        </div>
      ) : null}
    </Modal>
  );
}

function MessageBubble({
  message,
  customerName,
  mediaUrl,
  onOpenImage,
  onReloadMedia,
}: {
  message: ConsultationMessage;
  customerName: string;
  mediaUrl?: string;
  onOpenImage: (url: string) => void;
  onReloadMedia: (path: string) => void;
}) {
  const mine = message.sender === 'pharmacist';
  const kind = message.kind ?? 'text';
  return (
    <div className={`chat-bubble${mine ? ' mine' : ''}`}>
      <div className="chat-bubble-meta">
        <strong>{mine ? 'الصيدلي' : customerName}</strong>
        <span>{formatRelative(message.created_at)}</span>
      </div>

      {kind === 'image' ? (
        mediaUrl ? (
          <button
            type="button"
            className="chat-image"
            onClick={() => onOpenImage(mediaUrl)}
          >
            <img src={mediaUrl} alt="صورة في المحادثة" />
          </button>
        ) : (
          <div className="chat-media-loading">
            <Loader2 size={15} className="spin" />
            جارٍ تجهيز الصورة…
          </div>
        )
      ) : kind === 'audio' ? (
        mediaUrl ? (
          <ChatAudioPlayer
            src={mediaUrl}
            durationMs={message.duration_ms}
            mine={mine}
            onReload={() => {
              if (message.media_path) onReloadMedia(message.media_path);
            }}
          />
        ) : (
          <div className="chat-media-loading">
            <Loader2 size={15} className="spin" />
            جارٍ تجهيز الرسالة الصوتية…
          </div>
        )
      ) : (
        <p>{message.body}</p>
      )}

      <div className="chat-bubble-footer">
        <span>{formatRelative(message.created_at)}</span>
        {mine ? (
          <span className={message.read_by_user_at ? 'read' : ''}>
            {message.read_by_user_at ? (
              <>
                <CheckCheck size={13} /> تمت القراءة
              </>
            ) : (
              <>
                <Check size={13} /> تم الإرسال
              </>
            )}
          </span>
        ) : null}
      </div>
    </div>
  );
}

function ChatAudioPlayer({
  src,
  durationMs,
  mine,
  onReload,
}: {
  src: string;
  durationMs?: number | null;
  mine: boolean;
  onReload: () => void;
}) {
  const audioRef = useRef<HTMLAudioElement | null>(null);
  const [playing, setPlaying] = useState(false);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);
  const [current, setCurrent] = useState(0);
  const [duration, setDuration] = useState(() =>
    durationMs && durationMs > 0 ? durationMs / 1000 : 0,
  );

  useEffect(() => {
    setPlaying(false);
    setLoading(true);
    setError(false);
    setCurrent(0);
    setDuration(durationMs && durationMs > 0 ? durationMs / 1000 : 0);
    const audio = audioRef.current;
    if (!audio) return;
    audio.load();
    return () => {
      audio.pause();
    };
  }, [src, durationMs]);

  useEffect(
    () => () => {
      const audio = audioRef.current;
      if (!audio) return;
      audio.pause();
      audio.removeAttribute('src');
      audio.load();
    },
    [],
  );

  const toggle = async () => {
    const audio = audioRef.current;
    if (!audio) return;
    if (error) {
      setError(false);
      setLoading(true);
      audio.load();
      return;
    }
    if (playing) {
      audio.pause();
      return;
    }
    try {
      setLoading(true);
      await audio.play();
    } catch {
      setError(true);
      setLoading(false);
    }
  };

  const onLoadedMetadata = () => {
    const audio = audioRef.current;
    if (!audio) return;
    if (Number.isFinite(audio.duration) && audio.duration > 0) {
      setDuration(audio.duration);
    } else if (audio.duration === Infinity) {
      // بعض ملفات WebM لا تحمل مدة في الرأس. القفز لنهاية كبيرة
      // يجبر المتصفح على حساب المدة ثم نعيد الموضع للبداية.
      audio.currentTime = 1e101;
    }
    setLoading(false);
  };

  const onDurationChange = () => {
    const audio = audioRef.current;
    if (!audio) return;
    if (Number.isFinite(audio.duration) && audio.duration > 0) {
      setDuration(audio.duration);
      if (audio.currentTime > audio.duration) audio.currentTime = 0;
    }
  };

  const safeDuration =
    Number.isFinite(duration) && duration > 0 ? duration : 0;
  const progress =
    safeDuration > 0
      ? Math.min(100, Math.max(0, (current / safeDuration) * 100))
      : 0;
  const sliderStyle = { '--progress': `${progress}%` } as CSSProperties;

  return (
    <div className={`chat-audio${mine ? ' mine' : ''}`}>
      <audio
        ref={audioRef}
        src={src}
        preload="metadata"
        onLoadedMetadata={onLoadedMetadata}
        onDurationChange={onDurationChange}
        onTimeUpdate={(event) => setCurrent(event.currentTarget.currentTime)}
        onPlay={() => {
          setPlaying(true);
          setLoading(false);
          setError(false);
        }}
        onPause={() => setPlaying(false)}
        onEnded={() => {
          setPlaying(false);
          setCurrent(safeDuration);
        }}
        onWaiting={() => setLoading(true)}
        onCanPlay={() => setLoading(false)}
        onError={() => {
          setError(true);
          setLoading(false);
          setPlaying(false);
        }}
      />

      <div className="chat-audio-main">
        <button
          type="button"
          className="chat-audio-toggle"
          onClick={() => void toggle()}
          disabled={loading && !error}
          aria-label={
            error
              ? 'إعادة محاولة تشغيل التسجيل'
              : playing
                ? 'إيقاف مؤقت'
                : 'تشغيل التسجيل'
          }
          title={
            error
              ? 'إعادة المحاولة'
              : playing
                ? 'إيقاف مؤقت'
                : 'تشغيل'
          }
        >
          {loading && !error ? (
            <Loader2 size={16} className="spin" />
          ) : error ? (
            <RotateCcw size={16} />
          ) : playing ? (
            <Pause size={16} />
          ) : (
            <Play size={16} />
          )}
        </button>

        <div className="chat-audio-track">
          <input
            className="chat-audio-slider"
            type="range"
            min={0}
            max={safeDuration || 0}
            step={0.05}
            value={Math.min(current, safeDuration)}
            style={sliderStyle}
            disabled={!safeDuration || error}
            aria-label="موضع التشغيل"
            onChange={(event) => {
              const audio = audioRef.current;
              if (!audio) return;
              const value = Number(event.target.value);
              audio.currentTime = value;
              setCurrent(value);
            }}
          />
          <div className="chat-audio-meta">
            <span>{formatAudioTime(current)}</span>
            <span>
              {safeDuration > 0 ? formatAudioTime(safeDuration) : '—:—'}
            </span>
          </div>
        </div>
      </div>

      {error ? (
        <div className="chat-audio-error">
          تعذّر تشغيل التسجيل الصوتي.{' '}
          <button
            type="button"
            className="chat-audio-retry"
            onClick={onReload}
          >
            تحديث الرابط والمحاولة
          </button>
        </div>
      ) : null}
    </div>
  );
}

function formatAudioTime(seconds: number): string {
  if (!Number.isFinite(seconds) || seconds < 0) return '0:00';
  const whole = Math.floor(seconds);
  const minutes = Math.floor(whole / 60);
  const rest = whole % 60;
  return `${minutes}:${String(rest).padStart(2, '0')}`;
}

function toneClass(tone: PillTone): string {
  if (tone === 'coral') return 'coral';
  if (tone === 'neutral') return 'primary';
  return tone;
}
