import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { BriefcaseBusiness, Plus, Power, Users, RefreshCw, MapPin, Clock3 } from 'lucide-react';
import { supabase } from '../../lib/production';
import { useApp } from '../../context/AppContext';

type Job = {
  id: string;
  business_id: string;
  owner_user_id: string;
  title: string;
  company_name: string;
  category: string | null;
  location: string | null;
  job_type: string | null;
  salary_range: string | null;
  description: string | null;
  requirements: string | null;
  is_active: boolean;
};

type Applicant = {
  id: string;
  job_id: string;
  applicant_name: string;
  applicant_phone: string;
  qualifications: string;
  cv_summary_text: string;
  created_at: string;
};

type JobForm = {
  title: string;
  category: string;
  location: string;
  jobType: string;
  salaryRange: string;
  description: string;
  requirements: string;
};

const EMPTY_FORM: JobForm = {
  title: '',
  category: '',
  location: '',
  jobType: 'دوام كامل',
  salaryRange: '',
  description: '',
  requirements: '',
};

const ALLOWED_CREATOR_ROLES = new Set([
  'OWNER',
  'BUSINESS_OWNER',
  'ADMIN',
  'MANAGER',
  'SERVICE_PROVIDER',
  'STAFF',
]);

const isMissingJobsRpc = (error: { code?: string; message?: string } | null, functionName: string): boolean => {
  const code = String(error?.code || '').toUpperCase();
  const message = String(error?.message || '').toLowerCase();
  return (code === 'PGRST202' || code === '42883') && message.includes(functionName.toLowerCase());
};

export const BusinessJobsManager: React.FC = () => {
  const { currentBusiness, authSession } = useApp();
  const [jobs, setJobs] = useState<Job[]>([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState('');
  const [backendAvailable, setBackendAvailable] = useState(true);
  const [form, setForm] = useState<JobForm>(() => ({
    ...EMPTY_FORM,
    location: [currentBusiness?.markaz, currentBusiness?.governorate].filter(Boolean).join('، '),
  }));
  const [showForm, setShowForm] = useState(false);
  const [saving, setSaving] = useState(false);
  const [busyJobId, setBusyJobId] = useState('');
  const [notice, setNotice] = useState('');
  const [error, setError] = useState('');
  const [selectedApplicantsJob, setSelectedApplicantsJob] = useState<string | null>(null);
  const [applicants, setApplicants] = useState<Applicant[]>([]);
  const [applicantsLoading, setApplicantsLoading] = useState(false);
  const [applicantsError, setApplicantsError] = useState('');
  const jobsRequestRef = useRef(0);
  const applicantsRequestRef = useRef(0);

  const userId = authSession.userId || '';
  const membershipRole = String(authSession.membershipRole || '').toUpperCase();
  const canCreate = Boolean(
    backendAvailable &&
    !loading &&
    authSession.isAuthenticated &&
    userId &&
    ALLOWED_CREATOR_ROLES.has(membershipRole) &&
    !String(authSession.membershipBranchId || '').trim() &&
    currentBusiness?.tenantId
  );

  const ownedJobs = useMemo(
    () => jobs.filter((job) => job.owner_user_id === userId),
    [jobs, userId],
  );

  const loadJobs = useCallback(async () => {
    const requestId = ++jobsRequestRef.current;
    if (!currentBusiness?.id || !currentBusiness?.tenantId || !authSession.isAuthenticated || !userId) {
      setJobs([]);
      setLoading(false);
      return;
    }
    setJobs([]);
    setLoading(true);
    setLoadError('');
    setBackendAvailable(true);
    const { data, error: queryError } = await supabase.rpc('get_owned_business_jobs_backend', {
      p_tenant_id: currentBusiness.tenantId,
      p_business_id: currentBusiness.id,
    });

    if (requestId !== jobsRequestRef.current) return;
    if (queryError) {
      console.warn('[BusinessJobsManager] jobs read unavailable', queryError.code);
      if (isMissingJobsRpc(queryError, 'get_owned_business_jobs_backend')) {
        setBackendAvailable(false);
        setShowForm(false);
        setLoadError('');
      } else {
        setLoadError('تعذر تحميل إعلانات الوظائف. تأكد من تسجيل الدخول وصلاحيات النشاط.');
      }
      setJobs([]);
    } else {
      setJobs((data || []) as Job[]);
    }
    setLoading(false);
  }, [currentBusiness?.id, currentBusiness?.tenantId, authSession.isAuthenticated, userId]);

  useEffect(() => {
    void loadJobs();
  }, [loadJobs]);

  useEffect(() => {
    setForm({
      ...EMPTY_FORM,
      location: [currentBusiness?.markaz, currentBusiness?.governorate].filter(Boolean).join('، '),
    });
    applicantsRequestRef.current += 1;
    setSelectedApplicantsJob(null);
    setApplicants([]);
    setApplicantsLoading(false);
    setNotice('');
    setError('');
  }, [currentBusiness?.id, currentBusiness?.markaz, currentBusiness?.governorate]);

  const handleCreateJob = async (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setNotice('');
    setError('');

    if (!canCreate || !currentBusiness?.tenantId || !userId) {
      setError('لا تتضمن عضويتك صلاحية نشر الوظائف لهذا النشاط.');
      return;
    }
    if (form.title.trim().length < 2) {
      setError('اكتب المسمى الوظيفي بصورة واضحة.');
      return;
    }
    if ([form.category, form.location, form.jobType, form.salaryRange, form.description, form.requirements].some((value) => !value.trim())) {
      setError('استكمل التخصص ومكان العمل ونوع العمل والراتب والوصف والمتطلبات قبل نشر الوظيفة.');
      return;
    }

    setSaving(true);
    try {
      const { data: authData, error: authError } = await supabase.auth.getUser();
      if (authError || authData.user?.id !== userId) {
        throw new Error('AUTH_USER_MISMATCH');
      }
      if (authData.user.is_anonymous !== false) {
        throw new Error('AUTHENTICATED_USER_REQUIRED');
      }

      const { data, error: rpcError } = await supabase.rpc('create_job_backend', {
        p_user_id: userId,
        p_job_id: crypto.randomUUID(),
        p_tenant_id: currentBusiness.tenantId,
        p_business_id: currentBusiness.id,
        p_title: form.title.trim(),
        p_company_name: currentBusiness.name,
        p_category: form.category.trim(),
        p_location: form.location.trim(),
        p_job_type: form.jobType.trim(),
        p_salary_range: form.salaryRange.trim(),
        p_description: form.description.trim(),
        p_requirements: form.requirements.trim(),
      });

      if (rpcError) throw rpcError;
      if (!(data as { ok?: boolean } | null)?.ok) {
        throw new Error('JOB_CREATION_FAILED');
      }

      setNotice('تم نشر الوظيفة وربطها بصفحة النشاط.');
      setForm({
        ...EMPTY_FORM,
        location: [currentBusiness.markaz, currentBusiness.governorate].filter(Boolean).join('، '),
      });
      setShowForm(false);
      await loadJobs();
    } catch (cause) {
      const message = cause instanceof Error ? cause.message.toUpperCase() : '';
      if (message.includes('ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED')) {
        setError('نشر الوظائف يحتاج عضوية نشطة على مستوى النشاط بالكامل، وليس عضوية مقيدة بفرع.');
      } else if (message.includes('ACTIVE_BUSINESS_MEMBERSHIP_REQUIRED')) {
        setError('الحساب لا يمتلك عضوية نشطة تسمح بنشر الوظائف لهذا النشاط.');
      } else if (message.includes('AUTHENTICATED_USER_REQUIRED')) {
        setError('نشر الوظائف يتطلب حسابًا مسجلًا؛ لا يمكن النشر من جلسة مجهولة.');
      } else if (message.includes('AUTH_USER_MISMATCH')) {
        setError('انتهت جلسة الدخول. سجّل الدخول مرة أخرى ثم حاول.');
      } else if (message.includes('JOB_FIELDS_REQUIRED')) {
        setError('راجع المسمى الوظيفي واسم النشاط.');
      } else {
        setError('تعذر نشر الوظيفة حاليًا. تحقق من اتصالك وصلاحيات الحساب.');
      }
    } finally {
      setSaving(false);
    }
  };

  const toggleJob = async (job: Job) => {
    if (job.owner_user_id !== userId) {
      setError('إيقاف أو إعادة نشر الإعلان متاح لصاحب الإعلان فقط.');
      return;
    }
    if (!currentBusiness?.tenantId || !currentBusiness.id) {
      setError('تعذر تحديد نطاق النشاط الحالي.');
      return;
    }

    setBusyJobId(job.id);
    setNotice('');
    setError('');
    const { data, error: updateError } = await supabase.rpc('set_owned_job_active_backend', {
      p_tenant_id: currentBusiness.tenantId,
      p_business_id: currentBusiness.id,
      p_job_id: job.id,
      p_is_active: !job.is_active,
    });
    const result = data as { ok?: boolean; is_active?: boolean } | null;

    if (updateError || !result?.ok || typeof result.is_active !== 'boolean') {
      setError('تعذر تغيير حالة الإعلان. تأكد من أن الإعلان تابع لحسابك وأن عضويتك النشطة تشمل النشاط بالكامل.');
    } else {
      setJobs((current) => current.map((item) =>
        item.id === job.id ? { ...item, is_active: result.is_active as boolean } : item
      ));
      setNotice(result.is_active ? 'تم إعادة نشر الوظيفة.' : 'تم إيقاف استقبال طلبات التقديم على الوظيفة.');
      if (!result.is_active && selectedApplicantsJob === job.id) {
        applicantsRequestRef.current += 1;
        setSelectedApplicantsJob(null);
        setApplicants([]);
        setApplicantsLoading(false);
      }
    }
    setBusyJobId('');
  };

  const openApplicants = async (job: Job) => {
    if (job.owner_user_id !== userId) {
      setError('عرض بيانات المتقدمين متاح لصاحب الإعلان فقط.');
      return;
    }
    if (!currentBusiness?.tenantId || !currentBusiness.id) {
      setApplicantsError('تعذر تحديد نطاق النشاط الحالي.');
      return;
    }

    const requestId = ++applicantsRequestRef.current;
    setSelectedApplicantsJob(job.id);
    setApplicants([]);
    setApplicantsError('');
    setApplicantsLoading(true);

    const { data, error: queryError } = await supabase.rpc('get_owned_job_applications_backend', {
      p_tenant_id: currentBusiness.tenantId,
      p_business_id: currentBusiness.id,
      p_job_id: job.id,
    });

    if (requestId !== applicantsRequestRef.current) return;
    if (queryError) {
      console.warn('[BusinessJobsManager] applications read unavailable', queryError.code);
      setApplicantsError('تعذر تحميل طلبات التقديم. صلاحيات قاعدة البيانات تظل المرجع النهائي لعرض بيانات المتقدمين.');
    } else {
      setApplicants((data || []) as Applicant[]);
    }
    setApplicantsLoading(false);
  };

  const closeApplicants = () => {
    applicantsRequestRef.current += 1;
    setSelectedApplicantsJob(null);
    setApplicants([]);
    setApplicantsLoading(false);
    setApplicantsError('');
  };

  if (!currentBusiness) return null;

  if (!authSession.isAuthenticated || !userId) {
    return (
      <section className="rounded-2xl border border-amber-200 bg-amber-50 p-5 text-sm leading-7 text-amber-900">
        يجب تسجيل الدخول إلى حساب مرتبط بالنشاط لإدارة الوظائف وطلبات التقديم.
      </section>
    );
  }

  return (
    <section className="space-y-5">
      <div className="flex flex-col gap-3 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm sm:flex-row sm:items-center sm:justify-between">
        <div>
          <div className="flex items-center gap-2">
            <BriefcaseBusiness className="h-5 w-5 text-[#7a0000]" />
            <h2 className="text-lg font-black text-slate-900">وظائف النشاط</h2>
          </div>
          <p className="mt-1 text-sm leading-6 text-slate-500">أنشئ إعلانات مرتبطة بهذا النشاط، وتابع الطلبات التي أُرسلت إليها.</p>
        </div>
        <div className="flex flex-wrap gap-2">
          <button type="button" onClick={() => void loadJobs()} disabled={loading} className="inline-flex min-h-10 items-center gap-2 rounded-xl border border-slate-300 px-3 py-2 text-sm font-bold text-slate-700 hover:bg-slate-50 disabled:opacity-50">
            <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} /> تحديث
          </button>
          <button type="button" onClick={() => { setShowForm((value) => !value); setError(''); }} disabled={!canCreate} className="inline-flex min-h-10 items-center gap-2 rounded-xl bg-[#7a0000] px-4 py-2 text-sm font-bold text-white hover:bg-[#5e0000] disabled:cursor-not-allowed disabled:opacity-50">
            <Plus className="h-4 w-4" /> إضافة وظيفة
          </button>
        </div>
      </div>

      {!backendAvailable && !loading && (
        <div role="status" className="rounded-xl border border-slate-200 bg-slate-50 p-4 text-sm leading-7 text-slate-700">
          لم يتم تفعيل وحدة الوظائف في قاعدة البيانات لهذه البيئة بعد. لن يتاح النشر أو إدارة الطلبات قبل تطبيق ترحيلات الوظائف والتحقق منها.
        </div>
      )}
      {backendAvailable && !canCreate && (
        <p className="rounded-xl border border-amber-200 bg-amber-50 p-3 text-xs leading-6 text-amber-900">
          {String(authSession.membershipBranchId || '').trim()
            ? 'نشر الوظائف مرتبط بالنشاط بالكامل، لذلك لا تسمح العضوية المقيدة بفرع بإنشاء إعلان عام للنشاط.'
            : 'حسابك يستطيع مراجعة الإعلانات التي تسمح بها صلاحياته، لكن نشر وظيفة جديدة يتطلب عضوية نشاط نشطة بدور OWNER أو BUSINESS_OWNER أو ADMIN أو MANAGER أو SERVICE_PROVIDER أو STAFF.'}
        </p>
      )}
      {notice && <p role="status" className="rounded-xl border border-emerald-200 bg-emerald-50 p-3 text-sm text-emerald-800">{notice}</p>}
      {error && <p role="alert" className="rounded-xl border border-rose-200 bg-rose-50 p-3 text-sm text-rose-800">{error}</p>}

      {showForm && canCreate && (
        <form onSubmit={handleCreateJob} className="space-y-4 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm">
          <div>
            <h3 className="font-black text-slate-900">إعلان وظيفة جديدة</h3>
            <p className="mt-1 text-xs leading-6 text-slate-500">سيظهر الإعلان في قسم الوظائف بصفحة النشاط بعد نشره بنجاح.</p>
          </div>
          <div className="grid gap-3 sm:grid-cols-2">
            <label className="block text-xs font-bold text-slate-700 sm:col-span-2">
              المسمى الوظيفي *
              <input required minLength={2} maxLength={140} value={form.title} onChange={(event) => setForm((current) => ({ ...current, title: event.target.value }))} placeholder="مثال: محاسب عام" className="mt-1 min-h-11 w-full rounded-xl border border-slate-300 px-3 text-sm font-normal outline-none focus:border-[#7a0000]" />
            </label>
            <label className="block text-xs font-bold text-slate-700">
              التخصص
              <input required minLength={2} maxLength={100} value={form.category} onChange={(event) => setForm((current) => ({ ...current, category: event.target.value }))} placeholder="محاسبة / مبيعات / إدارة" className="mt-1 min-h-11 w-full rounded-xl border border-slate-300 px-3 text-sm font-normal outline-none focus:border-[#7a0000]" />
            </label>
            <label className="block text-xs font-bold text-slate-700">
              مكان العمل
              <input required maxLength={160} value={form.location} onChange={(event) => setForm((current) => ({ ...current, location: event.target.value }))} className="mt-1 min-h-11 w-full rounded-xl border border-slate-300 px-3 text-sm font-normal outline-none focus:border-[#7a0000]" />
            </label>
            <label className="block text-xs font-bold text-slate-700">
              نوع العمل
              <select required value={form.jobType} onChange={(event) => setForm((current) => ({ ...current, jobType: event.target.value }))} className="mt-1 min-h-11 w-full rounded-xl border border-slate-300 bg-white px-3 text-sm font-normal outline-none focus:border-[#7a0000]">
                <option>دوام كامل</option><option>دوام جزئي</option><option>عن بُعد</option><option>ورديات</option><option>تدريب</option><option>عمل مؤقت</option>
              </select>
            </label>
            <label className="block text-xs font-bold text-slate-700">
              الراتب أو النطاق
              <input required maxLength={100} value={form.salaryRange} onChange={(event) => setForm((current) => ({ ...current, salaryRange: event.target.value }))} placeholder="مثال: 8000 - 10000 جنيه" className="mt-1 min-h-11 w-full rounded-xl border border-slate-300 px-3 text-sm font-normal outline-none focus:border-[#7a0000]" />
            </label>
            <label className="block text-xs font-bold text-slate-700 sm:col-span-2">
              وصف الوظيفة
              <textarea required rows={4} maxLength={5000} value={form.description} onChange={(event) => setForm((current) => ({ ...current, description: event.target.value }))} className="mt-1 w-full rounded-xl border border-slate-300 px-3 py-2 text-sm font-normal outline-none focus:border-[#7a0000]" />
            </label>
            <label className="block text-xs font-bold text-slate-700 sm:col-span-2">
              المتطلبات والمؤهلات
              <textarea required rows={4} maxLength={4000} value={form.requirements} onChange={(event) => setForm((current) => ({ ...current, requirements: event.target.value }))} className="mt-1 w-full rounded-xl border border-slate-300 px-3 py-2 text-sm font-normal outline-none focus:border-[#7a0000]" />
            </label>
          </div>
          <div className="flex flex-wrap justify-end gap-2">
            <button type="button" onClick={() => setShowForm(false)} disabled={saving} className="min-h-10 rounded-xl border border-slate-300 px-4 py-2 text-sm font-bold text-slate-600">إلغاء</button>
            <button type="submit" disabled={saving} className="min-h-10 rounded-xl bg-[#7a0000] px-5 py-2 text-sm font-black text-white disabled:opacity-50">{saving ? 'جارٍ النشر…' : 'نشر الوظيفة'}</button>
          </div>
        </form>
      )}

      {loading ? (
        <p role="status" className="rounded-xl border border-slate-200 bg-white p-5 text-sm text-slate-500">جارٍ تحميل الوظائف…</p>
      ) : !backendAvailable ? (
        <div className="rounded-xl border border-dashed border-slate-300 bg-white p-8 text-center">
          <BriefcaseBusiness className="mx-auto h-8 w-8 text-slate-400" />
          <h3 className="mt-2 font-black text-slate-800">إدارة الوظائف غير مفعّلة بعد</h3>
          <p className="mt-1 text-sm text-slate-500">حدّث الصفحة بعد اكتمال ترحيلات قاعدة البيانات.</p>
        </div>
      ) : loadError ? (
        <div className="rounded-xl border border-amber-200 bg-amber-50 p-5 text-sm text-amber-900">
          {loadError}
          <button type="button" onClick={() => void loadJobs()} className="mr-3 font-black underline">إعادة المحاولة</button>
        </div>
      ) : jobs.length === 0 ? (
        <div className="rounded-xl border border-dashed border-slate-300 bg-white p-8 text-center">
          <BriefcaseBusiness className="mx-auto h-8 w-8 text-slate-400" />
          <h3 className="mt-2 font-black text-slate-800">لا توجد إعلانات وظائف لهذا النشاط</h3>
          <p className="mt-1 text-sm text-slate-500">ابدأ بإضافة أول وظيفة لتظهر في صفحة النشاط العامة.</p>
        </div>
      ) : (
        <div className="grid gap-3 lg:grid-cols-2">
          {jobs.map((job) => {
            const ownsJob = job.owner_user_id === userId;
            const canManageJob = ownsJob;
            return (
              <article key={job.id} className="rounded-2xl border border-slate-200 bg-white p-4 shadow-sm">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="min-w-0">
                    <h3 className="font-black text-slate-900">{job.title}</h3>
                    <p className="mt-1 text-xs text-slate-500">{job.category || job.company_name}</p>
                  </div>
                  <span className={`rounded-full px-3 py-1 text-xs font-bold ${job.is_active ? 'bg-emerald-50 text-emerald-800' : 'bg-slate-100 text-slate-600'}`}>
                    {job.is_active ? 'منشورة' : 'متوقفة'}
                  </span>
                </div>
                <div className="mt-3 flex flex-wrap gap-x-4 gap-y-2 text-xs text-slate-500">
                  {job.location && <span className="inline-flex items-center gap-1"><MapPin className="h-3.5 w-3.5" />{job.location}</span>}
                  {job.job_type && <span className="inline-flex items-center gap-1"><Clock3 className="h-3.5 w-3.5" />{job.job_type}</span>}
                  {job.salary_range && <span>{job.salary_range}</span>}
                </div>
                <div className="mt-4 flex flex-wrap gap-2">
                  {canManageJob && (
                    <>
                      <button type="button" onClick={() => void toggleJob(job)} disabled={busyJobId === job.id} className="inline-flex min-h-9 items-center gap-2 rounded-lg border border-slate-300 px-3 py-2 text-xs font-bold text-slate-700 hover:bg-slate-50 disabled:opacity-50">
                        <Power className="h-3.5 w-3.5" /> {busyJobId === job.id ? 'جارٍ التحديث…' : job.is_active ? 'إيقاف الإعلان' : 'إعادة النشر'}
                      </button>
                      <button type="button" onClick={() => void openApplicants(job)} className="inline-flex min-h-9 items-center gap-2 rounded-lg bg-slate-900 px-3 py-2 text-xs font-bold text-white hover:bg-slate-800">
                        <Users className="h-3.5 w-3.5" /> المتقدمون
                      </button>
                    </>
                  )}
                </div>
                {selectedApplicantsJob === job.id && canManageJob && (
                  <div className="mt-4 rounded-xl border border-slate-200 bg-slate-50 p-3">
                    <div className="mb-3 flex items-center justify-between gap-2">
                      <h4 className="text-sm font-black text-slate-900">طلبات التقديم</h4>
                      <button type="button" onClick={closeApplicants} className="text-xs font-bold text-slate-500 hover:text-slate-900">إغلاق</button>
                    </div>
                    {applicantsLoading ? <p className="text-xs text-slate-500">جارٍ تحميل الطلبات…</p>
                      : applicantsError ? <p role="alert" className="text-xs text-rose-700">{applicantsError}</p>
                      : applicants.length === 0 ? <p className="text-xs text-slate-500">لا توجد طلبات تقديم لهذه الوظيفة حتى الآن.</p>
                      : <div className="space-y-3">
                        {applicants.map((applicant) => (
                          <div key={applicant.id} className="rounded-lg border border-slate-200 bg-white p-3">
                            <div className="flex flex-wrap items-start justify-between gap-2">
                              <p className="font-bold text-slate-900">{applicant.applicant_name}</p>
                              <a href={`tel:${applicant.applicant_phone.replace(/[^+\d]/g, '')}`} className="text-xs font-bold text-[#7a0000] underline">{applicant.applicant_phone}</a>
                            </div>
                            <p className="mt-2 whitespace-pre-line text-xs leading-6 text-slate-700"><strong>المؤهلات: </strong>{applicant.qualifications}</p>
                            <p className="mt-1 whitespace-pre-line text-xs leading-6 text-slate-600"><strong>ملخص السيرة الذاتية: </strong>{applicant.cv_summary_text}</p>
                          </div>
                        ))}
                      </div>}
                  </div>
                )}
              </article>
            );
          })}
        </div>
      )}

      <p className="rounded-xl border border-slate-200 bg-slate-50 p-3 text-[11px] leading-6 text-slate-500">
        إيقاف الإعلان لا يحذف الوظيفة أو طلباتها السابقة. عرض طلبات المتقدمين وتغيير حالة الإعلان يخضعان لسياسات قاعدة البيانات وصاحب الإعلان المسجل.
      </p>
      <div className="sr-only" aria-live="polite">{ownedJobs.length} إعلانات أنشأتها بنفسك</div>
    </section>
  );
};
