import React, { useEffect, useState } from 'react';
import { BriefcaseBusiness, MapPin, Clock3 } from 'lucide-react';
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

export const BusinessJobsSection: React.FC = () => {
  const { currentBusiness } = useApp();
  const [jobs, setJobs] = useState<Job[]>([]);
  const [loading, setLoading] = useState(true);
  const [failed, setFailed] = useState(false);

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
      const { data, error } = await supabase
        .from('jobs')
        .select('id,title,company_name,category,location,job_type,salary_range,description,requirements')
        .eq('business_id', currentBusiness.id)
        .eq('is_active', true)
        .order('created_at', { ascending: false })
        .limit(30);
      if (!active) return;
      if (error) {
        console.warn('[BusinessJobsSection] jobs unavailable', error.code);
        setFailed(true);
        setJobs([]);
      } else {
        setJobs((data || []) as Job[]);
      }
      setLoading(false);
    };
    void load();
    return () => { active = false; };
  }, [currentBusiness?.id]);

  if (!currentBusiness) return null;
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
      {loading ? <p role="status" className="text-sm text-slate-500">جارٍ تحميل الوظائف…</p>
        : failed ? <p role="status" className="text-sm text-slate-500">تعذر تحميل الوظائف حاليًا. حاول مرة أخرى لاحقًا.</p>
        : <div className="grid gap-3 md:grid-cols-2">
          {jobs.map((job) => (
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
            </article>
          ))}
        </div>}
    </section>
  );
};
