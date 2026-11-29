import React, { useEffect, useMemo, useState } from 'react';
import { BriefcaseBusiness, MapPin, Clock3, Send, UserRound } from 'lucide-react';
import { supabase } from '../../lib/production';
import { useApp } from '../../context/AppContext';

type Job = {
  id: string;
  title: string;
  company_name: string;
  category: string | null;
  location: string | null;
  job_type: string | null;
  salary_range: string | null;
  description: string | null;
  requirements: string | null;
};

type ApplicationForm = {
  applicantName: string;
  applicantPhone: string;
  qualifications: string;
  cvSummary: string;
};

type ApplicationFeedback = {
  jobId: string;
  message: string;
  kind: 'success' | 'error';
};

const EMPTY_APPLICATION: ApplicationForm = {
  applicantName: '',
  applicantPhone: '',
  qualifications: '',
  cvSummary: '',
};

const toApplicationError = (message: string): string => {
  const code = message.toUpperCase();
  if (code.includes('JOB_NOT_ACTIVE')) return 'تم إغلاق هذه الوظيفة ولا يمكن استقبال طلبات جديدة.';
  if (code.includes('JOB_NOT_FOUND')) return 'الوظيفة لم تعد متاحة.';
  if (code.includes('APPLICANT_NAME_REQUIRED')) return 'اكتب اسمك بالكامل.';
  if (code.includes('APPLICANT_PHONE_REQUIRED')) return 'اكتب رقم هاتف للتواصل.';
  if (code.includes('QUALIFICATIONS_REQUIRED')) return 'اكتب مؤهلاتك أو خبراتك.';
  if (code.includes('CV_SUMMARY_REQUIRED')) return 'اكتب ملخص سيرتك الذاتية.';
  if (code.includes('APPLICANT_NAME_TOO_LONG')) return 'الاسم أطول من الحد المسموح.';
  if (code.includes('APPLICANT_PHONE_TOO_LONG')) return 'رقم الهاتف أطول من الحد المسموح.';
  if (code.includes('QUALIFICATIONS_TOO_LONG')) return 'المؤهلات والخبرات تجاوزت الحد المسموح.';
  if (code.includes('CV_SUMMARY_TOO_LONG')) return 'ملخص السيرة الذاتية تجاوز الحد المسموح.';
  if (code.includes('SUBMIT_JOB_APPLICATION_BACKEND') && (code.includes('PGRST202') || code.includes('42883') || code.includes('COULD NOT FIND THE FUNCTION'))) return 'خدمة التقديم لم تُفعّل في قاعدة البيانات بعد. حاول مرة أخرى بعد اكتمال التحديث.';
  if (code.includes('AUTHENTICATED_USER_REQUIRED')) return 'التقديم يتطلب تسجيل الدخول بحساب فعلي؛ الجلسة المجهولة لا يمكنها إرسال طلبات.';
  if (code.includes('AUTH_USER_MISMATCH')) return 'انتهت جلسة الدخول. سجّل الدخول مرة أخرى.';
  return 'تعذر إرسال طلب التقديم حاليًا. راجع البيانات وحاول مرة أخرى.';
};

const isMissingJobsRpc = (error: { code?: string; message?: string } | null, functionName: string): boolean => {
  const code = String(error?.code || '').toUpperCase();
  const message = String(error?.message || '').toLowerCase();
  return (code === 'PGRST202' || code === '42883') && message.includes(functionName.toLowerCase());
};

export const BusinessJobsSection: React.FC = () => {
  const { currentBusiness, authSession, setIsLoginModalOpen } = useApp();
  const [jobs, setJobs] = useState<Job[]>([]);
  const [loading, setLoading] = useState(true);
  const [failed, setFailed] = useState(false);
  const [backendUnavailable, setBackendUnavailable] = useState(false);
  const [retryKey, setRetryKey] = useState(0);
  const [selectedJobId, setSelectedJobId] = useState<string | null>(null);
  const [form, setForm] = useState<ApplicationForm>(EMPTY_APPLICATION);
  const [submitting, setSubmitting] = useState(false);
  const [appliedJobIds, setAppliedJobIds] = useState<string[]>([]);
  const [feedback, setFeedback] = useState<ApplicationFeedback | null>(null);

  const selectedJob = useMemo(
    () => jobs.find((job) => job.id === selectedJobId),
    [jobs, selectedJobId],
  );

  useEffect(() => {
    let active = true;
    const load = async () => {
      if (!currentBusiness?.id) {
        setJobs([]);
        setLoading(false);
        return;
      }

      setLoading(true);
      setFailed(false);
      setBackendUnavailable(false);
      const { data, error } = await supabase.rpc('get_public_business_jobs', {
        p_business_id: currentBusiness.id,
      });

      if (!active) return;
      if (error) {
        console.warn('[BusinessJobsSection] public jobs unavailable', error.code);
        if (isMissingJobsRpc(error, 'get_public_business_jobs')) {
          setBackendUnavailable(true);
          setFailed(false);
        } else {
          setFailed(true);
        }
        setJobs([]);
      } else {
        setJobs((data || []) as Job[]);
      }
      setLoading(false);
    };

    void load();
    return () => { active = false; };
  }, [currentBusiness?.id, retryKey]);

  const openApplication = (job: Job) => {
    if (!authSession.isAuthenticated || !authSession.userId) {
      setFeedback({
        jobId: job.id,
        kind: 'error',
        message: 'سجّل الدخول أولًا ثم اضغط على التقديم مرة أخرى.',
      });
      setIsLoginModalOpen(true);
      return;
    }

    setFeedback(null);
    setForm({
      ...EMPTY_APPLICATION,
      applicantName: authSession.subscriberName || '',
    });
    setSelectedJobId(job.id);
  };

  const submitApplication = async (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (!selectedJob) return;

    if (!authSession.isAuthenticated || !authSession.userId) {
      setIsLoginModalOpen(true);
      setFeedback({
        jobId: selectedJob.id,
        kind: 'error',
        message: 'سجّل الدخول أولًا لإرسال طلب التقديم.',
      });
      return;
    }

    setSubmitting(true);
    setFeedback(null);
    try {
      const { data: authData, error: authError } = await supabase.auth.getUser();
      const userId = authData.user?.id;
      if (authError || !userId || userId !== authSession.userId) {
        setIsLoginModalOpen(true);
        throw new Error('AUTH_USER_MISMATCH');
      }
      if (authData.user.is_anonymous !== false) {
        setIsLoginModalOpen(true);
        throw new Error('AUTHENTICATED_USER_REQUIRED');
      }

      const { data, error } = await supabase.rpc('submit_job_application_backend', {
        p_user_id: userId,
        p_job_id: selectedJob.id,
        p_applicant_name: form.applicantName.trim(),
        p_applicant_phone: form.applicantPhone.trim(),
        p_qualifications: form.qualifications.trim(),
        p_cv_summary_text: form.cvSummary.trim(),
      });

      if (error) throw error;
      const status = String((data as { status?: string } | null)?.status || '');
      if (status !== 'SUBMITTED' && status !== 'ALREADY_APPLIED') {
        throw new Error('APPLICATION_SUBMISSION_FAILED');
      }

      setAppliedJobIds((current) => current.includes(selectedJob.id) ? current : [...current, selectedJob.id]);
      setSelectedJobId(null);
      setFeedback({
        jobId: selectedJob.id,
        kind: 'success',
        message: status === 'ALREADY_APPLIED'
          ? 'سبق إرسال طلبك لهذه الوظيفة. لا تحتاج إلى إرساله مرة أخرى.'
          : 'تم استلام طلب التقديم بنجاح.',
      });
      setForm(EMPTY_APPLICATION);
    } catch (error) {
      const message = error instanceof Error ? error.message : '';
      setFeedback({
        jobId: selectedJob.id,
        kind: 'error',
        message: toApplicationError(message),
      });
    } finally {
      setSubmitting(false);
    }
  };

  if (!currentBusiness || backendUnavailable) return null;
  if (!loading && !failed && jobs.length === 0) return null;

  return (
    <section aria-labelledby="business-jobs-title" className="mx-auto my-6 w-[calc(100%-2rem)] max-w-7xl rounded-2xl border border-slate-200 bg-white p-5 shadow-sm sm:p-7">
      <div className="mb-5 flex items-start gap-3">
        <span className="rounded-xl bg-blue-50 p-3 text-blue-700"><BriefcaseBusiness aria-hidden="true" /></span>
        <div>
          <h2 id="business-jobs-title" className="text-xl font-bold text-slate-900">الوظائف المتاحة</h2>
          <p className="mt-1 text-sm text-slate-600">فرص العمل المنشورة من {currentBusiness.name}</p>
        </div>
      </div>

      {loading ? (
        <p role="status" className="text-sm text-slate-500">جارٍ تحميل الوظائف…</p>
      ) : failed ? (
        <div className="rounded-xl border border-amber-200 bg-amber-50 p-4 text-sm text-amber-900">
          <p>تعذر تحميل الوظائف حاليًا.</p>
          <button type="button" onClick={() => setRetryKey((value) => value + 1)} className="mt-3 rounded-lg border border-amber-300 px-3 py-2 font-bold hover:bg-amber-100">
            إعادة المحاولة
          </button>
        </div>
      ) : (
        <div className="grid gap-3 md:grid-cols-2">
          {jobs.map((job) => {
            const isApplied = appliedJobIds.includes(job.id);
            const isSelected = selectedJobId === job.id;
            return (
              <article key={job.id} className="rounded-xl border border-slate-200 p-4">
                <h3 className="font-bold text-slate-900">{job.title}</h3>
                <p className="mt-1 text-sm text-slate-600">{job.category || job.company_name}</p>
                <div className="mt-3 flex flex-wrap gap-x-4 gap-y-2 text-xs text-slate-500">
                  {job.location && <span className="inline-flex items-center gap-1"><MapPin size={14} aria-hidden="true" />{job.location}</span>}
                  {job.job_type && <span className="inline-flex items-center gap-1"><Clock3 size={14} aria-hidden="true" />{job.job_type}</span>}
                  {job.salary_range && <span>{job.salary_range}</span>}
                </div>
                {job.description && <p className="mt-3 whitespace-pre-line text-sm leading-7 text-slate-700">{job.description}</p>}
                {job.requirements && <p className="mt-2 whitespace-pre-line text-xs leading-6 text-slate-500"><strong>المتطلبات: </strong>{job.requirements}</p>}

                {feedback?.jobId === job.id && (
                  <p role="status" className={`mt-3 rounded-lg px-3 py-2 text-xs leading-6 ${feedback.kind === 'success' ? 'bg-emerald-50 text-emerald-800' : 'bg-amber-50 text-amber-900'}`}>
                    {feedback.message}
                  </p>
                )}

                {isApplied ? (
                  <button type="button" disabled className="mt-4 inline-flex cursor-not-allowed items-center gap-2 rounded-lg bg-emerald-50 px-4 py-2.5 text-sm font-bold text-emerald-800">
                    تم إرسال الطلب
                  </button>
                ) : !isSelected ? (
                  <button type="button" onClick={() => openApplication(job)} className="mt-4 inline-flex items-center gap-2 rounded-lg bg-[#7a0000] px-4 py-2.5 text-sm font-bold text-white hover:bg-[#5e0000]">
                    <Send size={15} aria-hidden="true" />
                    قدّم الآن
                  </button>
                ) : (
                  <form onSubmit={submitApplication} className="mt-4 space-y-3 rounded-xl border border-slate-200 bg-slate-50 p-3">
                    <div className="flex items-center justify-between gap-3">
                      <h4 className="font-bold text-slate-900">بيانات التقديم</h4>
                      <button type="button" onClick={() => setSelectedJobId(null)} disabled={submitting} className="text-xs font-bold text-slate-500 hover:text-slate-800">
                        إلغاء
                      </button>
                    </div>
                    <label className="block text-xs font-bold text-slate-700">
                      الاسم بالكامل
                      <input required maxLength={120} value={form.applicantName} onChange={(event) => setForm((current) => ({ ...current, applicantName: event.target.value }))} className="mt-1 min-h-11 w-full rounded-lg border border-slate-300 bg-white px-3 text-sm font-normal outline-none focus:border-[#7a0000]" />
                    </label>
                    <label className="block text-xs font-bold text-slate-700">
                      رقم الهاتف
                      <input required type="tel" inputMode="tel" maxLength={30} value={form.applicantPhone} onChange={(event) => setForm((current) => ({ ...current, applicantPhone: event.target.value }))} className="mt-1 min-h-11 w-full rounded-lg border border-slate-300 bg-white px-3 text-sm font-normal outline-none focus:border-[#7a0000]" />
                    </label>
                    <label className="block text-xs font-bold text-slate-700">
                      المؤهلات والخبرات
                      <textarea required rows={3} maxLength={2000} value={form.qualifications} onChange={(event) => setForm((current) => ({ ...current, qualifications: event.target.value }))} className="mt-1 w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm font-normal outline-none focus:border-[#7a0000]" />
                    </label>
                    <label className="block text-xs font-bold text-slate-700">
                      ملخص السيرة الذاتية
                      <textarea required rows={4} maxLength={4000} value={form.cvSummary} onChange={(event) => setForm((current) => ({ ...current, cvSummary: event.target.value }))} className="mt-1 w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm font-normal outline-none focus:border-[#7a0000]" />
                    </label>
                    <p className="text-[11px] leading-5 text-slate-500">يُرسل ملخص السيرة الذاتية كنص. رفع ملف PDF أو Word غير مفعّل في هذه المرحلة.</p>
                    <button type="submit" disabled={submitting} className="inline-flex min-h-11 w-full items-center justify-center gap-2 rounded-lg bg-[#7a0000] px-4 py-2.5 text-sm font-bold text-white hover:bg-[#5e0000] disabled:cursor-wait disabled:opacity-60">
                      <UserRound size={15} aria-hidden="true" />
                      {submitting ? 'جارٍ إرسال الطلب…' : 'إرسال طلب التقديم'}
                    </button>
                  </form>
                )}
              </article>
            );
          })}
        </div>
      )}
    </section>
  );
};
