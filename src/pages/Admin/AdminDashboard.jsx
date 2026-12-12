import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { api } from '../../services/api';
import { influencerApi, packageApi } from '../../services/marketplaceApi';
import './AdminDashboard.css';
import { toast } from 'sonner';
import { Users, FileText, UserCheck, Clock, Briefcase, TrendingUp, Shield, LayoutDashboard, MessageCircle, RefreshCw } from 'lucide-react';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, AreaChart, Area } from 'recharts';
import { useAuth } from '../../context/AuthContext';
import { can } from '../../lib/access';

const TITLES = {
    overview: 'Home', analytics: 'Analytics', content: 'Generated content', failures: 'Failures',
    influencers: 'Creators', packages: 'Packages',
};

// Package prices are stored in cents; subscription payments are stored in whole shillings.
const formatShillings = amount => new Intl.NumberFormat('en-KE', { style: 'currency', currency: 'KES', minimumFractionDigits: 0 }).format(amount || 0);
const formatCents = cents => formatShillings((cents || 0) / 100);

export default function AdminDashboard({ tab }) {
    const [loading, setLoading] = useState(true);
    const [data, setData] = useState({});
    const { user } = useAuth();
    const navigate = useNavigate();
    const seesMoney = can(user, 'money');

    const fetchAdminData = useCallback(async () => {
        setLoading(true);
        try {
            if (tab === 'content') {
                const content = await api.getAdminContent();
                setData(d => ({ ...d, content }));
            } else if (tab === 'failures') {
                const failures = await api.getGeneratorFailures();
                setData(d => ({ ...d, failures }));
            } else if (tab === 'influencers') {
                const res = await influencerApi.getAllAdmin();
                setData(d => ({ ...d, influencers: res.influencers || [] }));
            } else if (tab === 'packages') {
                const res = await packageApi.getAllAdmin();
                setData(d => ({ ...d, packages: res.packages || [] }));
            } else if (tab === 'analytics') {
                const [dashboard, revenueChart, userChart] = await Promise.all([
                    api.getAnalyticsDashboard(),
                    seesMoney ? api.getRevenueChart() : null,
                    api.getUserGrowthChart()
                ]);
                setData(d => ({ ...d, analytics: { ...dashboard, revenueChart, userChart } }));
            } else {
                const [stats, latest] = await Promise.all([api.getAdminStats(), api.request('/admin/latest')]);
                setData(d => ({ ...d, stats, latest }));
            }
        } catch (error) {
            console.error('Error fetching admin data:', error);
            toast.error('Failed to load data: ' + error.message);
        } finally {
            setLoading(false);
        }
    }, [tab, seesMoney]);

    useEffect(() => { fetchAdminData(); }, [fetchAdminData]);

    const handleVerifyInfluencer = async (influencerId, action) => {
        try {
            await influencerApi.verify(influencerId, action);
            fetchAdminData();
            toast.success(`Influencer ${action}ed`);
        } catch (error) {
            console.error('Error verifying influencer:', error);
            toast.error('Failed to update influencer status');
        }
    };

    const plain = tab === 'overview' || tab === 'analytics';

    return (
        <div>
            <div className="flex justify-between items-center gap-3 mb-4 sm:mb-6">
                <h1 className="text-2xl font-bold text-gray-900">{TITLES[tab]}</h1>
                <button type="button" onClick={fetchAdminData} className="p-2 hover:bg-gray-200 rounded-lg text-gray-500" aria-label="Reload">
                    <RefreshCw size={18} />
                </button>
            </div>
            {loading ? (
                <div className="py-20 flex flex-col items-center justify-center">
                    <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-indigo-600 mb-4"></div>
                    <p className="text-gray-500 font-medium">Loading data...</p>
                </div>
            ) : (
                <div className={plain ? '' : 'bg-white rounded-xl shadow-sm border border-gray-200 overflow-hidden'}>
                    {tab === 'overview' && <OverviewDashboard stats={data.stats} latest={data.latest} navigate={navigate} seesMoney={seesMoney} />}
                    {tab === 'content' && <ContentManagement content={data.content || []} />}
                    {tab === 'failures' && <FailureManagement failures={data.failures || []} />}
                    {tab === 'influencers' && <InfluencerManagement influencers={data.influencers || []} onVerify={handleVerifyInfluencer} />}
                    {tab === 'packages' && <PackageManagement packages={data.packages || []} formatPrice={formatCents} />}
                    {tab === 'analytics' && data.analytics && <AnalyticsDashboard data={data.analytics} />}
                </div>
            )}
        </div>
    );
}

// --- Sub-components ---

function ContentManagement({ content }) {
    return (
        <div className="overflow-x-auto">
            <table className="min-w-full border-collapse">
                <thead>
                    <tr className="text-left bg-gray-50 border-b border-gray-200">
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Content ID</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Ref Trend</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Status</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Generated</th>
                    </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                    {content.map(c => (
                        <tr key={c.id} className="hover:bg-gray-50 transition-colors">
                            <td className="p-4 font-mono text-xs text-gray-500">{c.id.substring(0, 8)}...</td>
                            <td className="p-4">
                                <div className="font-medium text-gray-900 line-clamp-1 max-w-xs">{c.trend}</div>
                            </td>
                            <td className="p-4">
                                <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${c.status === 'approved' ? 'bg-green-100 text-green-800' : 'bg-yellow-100 text-yellow-800'}`}>
                                    {c.status}
                                </span>
                            </td>
                            <td className="p-4 text-sm text-gray-500">{new Date(c.generated_at).toLocaleString()}</td>
                        </tr>
                    ))}
                    {content.length === 0 && <tr><td colSpan="4" className="p-8 text-center text-gray-500 italic">No content found</td></tr>}
                </tbody>
            </table>
        </div>
    );
}

function FailureManagement({ failures }) {
    return (
        <div className="overflow-x-auto">
            <table className="min-w-full border-collapse">
                <thead>
                    <tr className="text-left bg-gray-50 border-b border-gray-200">
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Timestamp</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Details</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Error</th>
                    </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                    {failures.map(fail => (
                        <tr key={fail.id} className="hover:bg-red-50/30 transition-colors">
                            <td className="p-4 text-sm text-gray-600 whitespace-nowrap">{new Date(fail.timestamp).toLocaleString()}</td>
                            <td className="p-4">
                                <div className="text-xs text-gray-500 mb-1">Brand: <span className="font-mono">{fail.brand_id?.substring(0, 8)}</span></div>
                                <div className="font-medium text-gray-900">{fail.trend}</div>
                            </td>
                            <td className="p-4 text-red-600 text-sm font-mono whitespace-pre-wrap max-w-md">{fail.error_message}</td>
                        </tr>
                    ))}
                    {failures.length === 0 && <tr><td colSpan="3" className="p-8 text-center text-green-600 font-medium bg-green-50/30">✅ No failures recorded</td></tr>}
                </tbody>
            </table>
        </div>
    );
}

function InfluencerManagement({ influencers, onVerify }) {
    return (
        <div className="overflow-x-auto">
            <table className="min-w-full border-collapse">
                <thead>
                    <tr className="text-left bg-gray-50 border-b border-gray-200">
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Influencer</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Niche</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Followers</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Status</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Actions</th>
                    </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                    {influencers.map(inf => (
                        <tr key={inf.id} className="hover:bg-gray-50 transition-colors">
                            <td className="p-4">
                                <Link to={`/marketplace/influencer/${inf.id}`} className="flex items-center gap-3 hover:opacity-80 transition-opacity">
                                    <div className="w-10 h-10 bg-indigo-100 rounded-full flex items-center justify-center overflow-hidden flex-shrink-0 border-2 border-white shadow-sm">
                                        {inf.profile_picture_url ? (
                                            <img src={inf.profile_picture_url} className="w-full h-full object-cover" />
                                        ) : (
                                            <span className="text-indigo-600 font-bold">{inf.display_name?.[0]}</span>
                                        )}
                                    </div>
                                    <div>
                                        <div className="font-bold text-gray-900">{inf.display_name}</div>
                                        <div className="text-[10px] text-gray-500 font-medium">@{inf.handle || 'influencer'}</div>
                                    </div>
                                </Link>
                            </td>
                            <td className="p-4 text-sm font-medium text-gray-600">
                                <span className="px-2 py-0.5 bg-gray-100 rounded text-[10px] uppercase tracking-wider">{inf.niche}</span>
                            </td>
                            <td className="p-4 text-sm text-gray-900 font-bold">{new Intl.NumberFormat().format(inf.follower_count || 0)}</td>
                            <td className="p-4">
                                <span className={`px-2 py-0.5 rounded-full text-[10px] uppercase tracking-widest font-bold ${inf.verification_status === 'approved' ? 'bg-green-100 text-green-700' : 'bg-yellow-100 text-yellow-700'}`}>
                                    {inf.verification_status || 'pending'}
                                </span>
                            </td>
                            <td className="p-4">
                                <div className="flex gap-2">
                                    {(inf.whatsapp_number || inf.phone_number) && (
                                        <a 
                                            href={`https://wa.me/${(inf.whatsapp_number || inf.phone_number).replace(/\D/g, '')}`} 
                                            target="_blank" 
                                            rel="noreferrer"
                                            className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-green-600 text-white text-xs font-bold rounded-lg hover:bg-green-700 transition-all shadow-sm shadow-green-100"
                                            title="Initiate WhatsApp Chat"
                                        >
                                            <MessageCircle size={14} />
                                            <span>WhatsApp</span>
                                        </a>
                                    )}
                                    {inf.verification_status === 'pending' && (
                                        <>
                                            <button className="px-3 py-1.5 bg-indigo-600 text-white text-xs font-bold rounded-lg hover:bg-indigo-700 transition-all shadow-sm" onClick={() => onVerify(inf.id, 'approve')}>Approve</button>
                                            <button className="px-3 py-1.5 bg-white border border-red-200 text-red-600 text-xs font-bold rounded-lg hover:bg-red-50 transition-all" onClick={() => onVerify(inf.id, 'reject')}>Reject</button>
                                        </>
                                    )}
                                </div>
                            </td>
                        </tr>
                    ))}
                    {influencers.length === 0 && <tr><td colSpan="5" className="p-8 text-center text-gray-500 italic">No influencers found</td></tr>}
                </tbody>
            </table>
        </div>
    );
}

function PackageManagement({ packages, formatPrice }) {
    return (
        <div className="overflow-x-auto">
            <table className="min-w-full border-collapse">
                <thead>
                    <tr className="text-left bg-gray-50 border-b border-gray-200">
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Package</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Influencer</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Price</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Status</th>
                        <th className="p-4 text-xs font-semibold text-gray-500 uppercase tracking-wider">Sales</th>
                    </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                    {packages.map(pkg => (
                        <tr key={pkg.id} className="hover:bg-gray-50 transition-colors">
                            <td className="p-4 font-medium text-gray-900">{pkg.name}</td>
                            <td className="p-4 text-sm text-gray-600">{pkg.influencer?.display_name || 'N/A'}</td>
                            <td className="p-4 font-mono text-sm text-gray-900">{formatPrice(pkg.price)}</td>
                            <td className="p-4"><span className="px-2 py-1 bg-gray-100 rounded-full text-xs font-medium capitalize text-gray-600">{pkg.status}</span></td>
                            <td className="p-4 text-sm text-gray-600">{pkg.times_purchased}</td>
                        </tr>
                    ))}
                    {packages.length === 0 && <tr><td colSpan="5" className="p-8 text-center text-gray-500 italic">No packages found</td></tr>}
                </tbody>
            </table>
        </div>
    );
}

function OverviewDashboard({ stats, latest, navigate, seesMoney }) {
    if (!stats) return <div className="p-8 text-center text-gray-500">Loading overview...</div>;

    return (
        <div className="space-y-6">
            {/* Financial Stats */}
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-3 sm:gap-6">
                {seesMoney && <StatsCard icon={Shield} title="Total Revenue" value={formatShillings(stats?.revenue?.total)} color="bg-green-50 text-green-600" />}
                <StatsCard icon={Shield} title="Active Subscriptions" value={stats?.revenue?.active_subscriptions} color="bg-indigo-50 text-indigo-600" />
                {/* Note: Pending transactions not yet in API */}
            </div>

            {/* Usage Stats Cards */}
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-6">
                <StatsCard icon={Users} title="Total Users" value={stats?.users?.total} color="bg-blue-50 text-blue-600" />
                <StatsCard icon={Briefcase} title="Total Brands" value={stats?.users?.brands} color="bg-blue-50 text-blue-600" />
                <StatsCard icon={UserCheck} title="Influencers" value={stats?.users?.influencers} color="bg-teal-50 text-teal-600" />
                <StatsCard icon={FileText} title="Content Generated" value={stats?.content} color="bg-orange-50 text-orange-600" />
            </div>

            {/* Complete Model Overview */}
            {stats?.model_counts && (
                <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden p-6 mt-8">
                    <h3 className="font-bold text-gray-900 mb-4 flex items-center gap-2">
                        <LayoutDashboard size={18} className="text-gray-400" />
                        Platform Model Overview
                    </h3>
                    <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-4">
                        {Object.entries(stats.model_counts).map(([modelName, count], idx) => (
                            <div key={idx} className="bg-gray-50 p-4 rounded-lg border border-gray-100 flex flex-col justify-between hover:bg-indigo-50 hover:border-indigo-100 transition-colors">
                                <span className="text-xs font-semibold text-gray-500 uppercase">{modelName}</span>
                                <span className="text-xl font-bold text-gray-900 mt-2">{count.toLocaleString()}</span>
                            </div>
                        ))}
                    </div>
                </div>
            )}

            {/* Recent Transactions Table */}
            {seesMoney && <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
                <div className="px-6 py-4 border-b border-gray-100 flex items-center justify-between">
                    <h3 className="font-bold text-gray-900 flex items-center gap-2">
                        <Clock size={18} className="text-gray-400" />
                        Recent Transactions
                    </h3>
                </div>
                <div className="overflow-x-auto">
                    <table className="w-full text-left">
                        <thead className="bg-gray-50 border-b border-gray-100">
                            <tr>
                                <th className="px-6 py-3 text-xs font-semibold text-gray-500 uppercase">Date</th>
                                <th className="px-6 py-3 text-xs font-semibold text-gray-500 uppercase">User</th>
                                <th className="px-6 py-3 text-xs font-semibold text-gray-500 uppercase">Amount</th>
                                <th className="px-6 py-3 text-xs font-semibold text-gray-500 uppercase">Status</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-gray-50">
                            {stats?.recent_transactions?.map(tx => (
                                <tr key={tx.id}>
                                    <td className="px-6 py-4 text-sm text-gray-500">{new Date(tx.created_at).toLocaleDateString()}</td>
                                    <td className="px-6 py-4 text-sm text-gray-900">{tx.user_email}</td>
                                    <td className="px-6 py-4 text-sm text-gray-900 font-medium">{tx.currency} {tx.amount}</td>
                                    <td className="px-6 py-4">
                                        <span className={`inline-flex px-2 py-0.5 rounded-full text-xs font-medium ${tx.status === 'success' ? 'bg-green-100 text-green-700' : tx.status === 'pending' ? 'bg-yellow-100 text-yellow-700' : 'bg-red-100 text-red-700'}`}>
                                            {tx.status}
                                        </span>
                                    </td>
                                </tr>
                            ))}
                            {(!stats?.recent_transactions || stats?.recent_transactions.length === 0) && (
                                <tr>
                                    <td colSpan="4" className="px-6 py-8 text-center text-sm text-gray-500 italic">No recent transactions</td>
                                </tr>
                            )}
                        </tbody>
                    </table>
                </div>
            </div>}

            {/* Latest Activity */}
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
                <LatestSection title="Latest Users" icon={Users} items={latest?.users} renderItem={user => (
                    <div key={user.id} className="flex justify-between items-center gap-3 py-3 border-b border-gray-50 last:border-0 cursor-pointer hover:bg-gray-50 px-2 -mx-2 rounded-lg transition-colors" onClick={() => navigate(`/admin/user/${user.id}`)}>
                        <div>
                            <p className="font-medium text-sm text-gray-900">{user.name}</p>
                            <p className="text-xs text-gray-500 break-all">{user.email}</p>
                        </div>
                        <span className="text-xs text-gray-400">{new Date(user.created_at).toLocaleDateString()}</span>
                    </div>
                )} />

                <LatestSection title="Latest Brands" icon={Briefcase} items={latest?.brands} renderItem={brand => (
                    <div key={brand.id} className="flex justify-between items-center py-3 border-b border-gray-50 last:border-0 cursor-pointer hover:bg-gray-50 px-2 -mx-2 rounded-lg transition-colors" onClick={() => navigate(`/brand/${brand.id}`)}>
                        <div>
                            <p className="font-medium text-sm text-gray-900">{brand.name}</p>
                            <p className="text-xs text-gray-500">{brand.industry}</p>
                        </div>
                        <span className="text-xs text-gray-400">{new Date(brand.created_at).toLocaleDateString()}</span>
                    </div>
                )} />

                <LatestSection title="Latest Trends" icon={TrendingUp} items={latest?.trends} renderItem={trend => (
                    <div key={trend.id} className="flex justify-between items-center py-3 border-b border-gray-50 last:border-0">
                        <div className="flex-1 min-w-0 pr-4">
                            <p className="font-medium text-sm text-gray-900 truncate">{trend.topic}</p>
                            <p className="text-xs text-gray-500">{trend.source}</p>
                        </div>
                        <span className="text-xs text-gray-400 whitespace-nowrap">{new Date(trend.timestamp).toLocaleTimeString()}</span>
                    </div>
                )} />

                <LatestSection title="Latest Content" icon={FileText} items={latest?.content} renderItem={content => (
                    <div key={content.id} className="flex justify-between items-center py-3 border-b border-gray-50 last:border-0 cursor-pointer hover:bg-gray-50 px-2 -mx-2 rounded-lg transition-colors" onClick={() => navigate(`/dashboard/content/${content.id}/edit`, { state: { item: content } })}>
                        <div className="flex-1 min-w-0 pr-4">
                            <p className="font-medium text-sm text-gray-900 truncate">{content.trend}</p>
                            <p className="text-xs text-gray-500 capitalize">{content.status}</p>
                        </div>
                        <span className="text-xs text-gray-400 whitespace-nowrap">{new Date(content.generated_at).toLocaleTimeString()}</span>
                    </div>
                )} />
            </div>
        </div>
    );
}

function StatsCard({ icon: Icon, title, value, color }) {
    return (
        <div className="bg-white p-4 sm:p-6 rounded-xl shadow-sm border border-gray-100 flex items-center gap-3 sm:gap-4">
            <div className={`hidden sm:flex w-12 h-12 shrink-0 rounded-lg items-center justify-center ${color}`}>
                <Icon size={24} />
            </div>
            <div>
                <p className="text-sm text-gray-500 font-medium">{title}</p>
                <p className="text-2xl font-bold text-gray-900">{value ?? '-'}</p>
            </div>
        </div>
    );
}

function LatestSection({ title, icon: Icon, items, renderItem }) {
    return (
        <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
            <div className="px-6 py-4 border-b border-gray-100 flex items-center gap-2">
                <Icon size={18} className="text-gray-400" />
                <h3 className="font-bold text-gray-900">{title}</h3>
            </div>
            <div className="px-6 py-2">
                {items?.length > 0 ? items.map(renderItem) : <p className="py-4 text-sm text-gray-500 text-center">No activity yet</p>}
            </div>
        </div>
    );
}

function AnalyticsDashboard({ data }) {
    if (!data) return null;

    return (
        <div className="space-y-6">
            {/* KPI Cards */}
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                {data.revenue && <div className="bg-gradient-to-br from-indigo-500 to-indigo-600 rounded-xl p-6 text-white shadow-lg shadow-indigo-200">
                    <div className="opacity-80 text-sm font-medium mb-1">Total Revenue</div>
                    <div className="text-3xl font-bold">{formatShillings(data.revenue.total)}</div>
                    <div className="text-xs opacity-70 mt-2">
                        {formatShillings(data.revenue.this_month)} this month
                    </div>
                </div>}

                <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
                    <div className="text-gray-500 text-sm font-medium mb-1">Users</div>
                    <div className="text-3xl font-bold text-gray-900">{data.users.total}</div>
                    <div className="text-xs text-green-600 font-medium mt-2">
                        +{data.users.new_today} today
                    </div>
                </div>

                <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
                    <div className="text-gray-500 text-sm font-medium mb-1">Content Generated</div>
                    <div className="text-3xl font-bold text-gray-900">{data.content.total}</div>
                    <div className="text-xs text-indigo-600 font-medium mt-2">
                        +{data.content.generated_today} today
                    </div>
                </div>

                <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
                    <div className="text-gray-500 text-sm font-medium mb-1">Marketplace</div>
                    <div className="flex gap-4 mt-2">
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.marketplace?.influencers || 0}</div>
                            <div className="text-xs text-gray-400">Profiles</div>
                        </div>
                        <div className="w-px bg-gray-200"></div>
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.marketplace?.campaigns || 0}</div>
                            <div className="text-xs text-gray-400">Campaigns</div>
                        </div>
                    </div>
                </div>

                <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
                    <div className="text-gray-500 text-sm font-medium mb-1">Influencers</div>
                    <div className="flex gap-4 mt-2">
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.influencers?.total_users || 0}</div>
                            <div className="text-xs text-gray-400">Raw Users</div>
                        </div>
                        <div className="w-px bg-gray-200"></div>
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.influencers?.profiles || 0}</div>
                            <div className="text-xs text-gray-400">Profiles</div>
                        </div>
                    </div>
                </div>

                <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
                    <div className="text-gray-500 text-sm font-medium mb-1">Commerce</div>
                    <div className="flex gap-4 mt-2">
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.commerce?.products || 0}</div>
                            <div className="text-xs text-gray-400">Products</div>
                        </div>
                        <div className="w-px bg-gray-200"></div>
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.commerce?.orders || 0}</div>
                            <div className="text-xs text-gray-400">Orders</div>
                        </div>
                    </div>
                </div>

                <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
                    <div className="text-gray-500 text-sm font-medium mb-1">Brands</div>
                    <div className="flex gap-4 mt-2">
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.brands?.total || 0}</div>
                            <div className="text-xs text-gray-400">Raw Brands</div>
                        </div>
                        <div className="w-px bg-gray-200"></div>
                        <div>
                            <div className="text-xl font-bold text-gray-900">{data.brands?.profiles || 0}</div>
                            <div className="text-xs text-gray-400">Profiles</div>
                        </div>
                    </div>
                </div>


            </div>

            {/* Charts */}
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
                {/* Revenue Chart */}
                {data.revenueChart && <div className="bg-white rounded-xl border border-gray-100 p-6 shadow-sm">
                    <h3 className="text-lg font-bold text-gray-900 mb-6">Revenue Trend (30 Days)</h3>
                    <div className="h-[300px] w-full">
                        <ResponsiveContainer width="100%" height="100%">
                            <AreaChart data={data.revenueChart}>
                                <defs>
                                    <linearGradient id="colorRevenue" x1="0" y1="0" x2="0" y2="1">
                                        <stop offset="5%" stopColor="#4F46E5" stopOpacity={0.8} />
                                        <stop offset="95%" stopColor="#4F46E5" stopOpacity={0} />
                                    </linearGradient>
                                </defs>
                                <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f3f4f6" />
                                <XAxis
                                    dataKey="date"
                                    tickFormatter={(str) => new Date(str).toLocaleDateString(undefined, { month: 'short', day: 'numeric' })}
                                    stroke="#9CA3AF"
                                    fontSize={12}
                                />
                                <YAxis
                                    stroke="#9CA3AF"
                                    fontSize={12}
                                    tickFormatter={(val) => `KSh ${val / 1000}k`}
                                />
                                <Tooltip
                                    formatter={(value) => formatShillings(value)}
                                    labelFormatter={(label) => new Date(label).toLocaleDateString()}
                                />
                                <Area
                                    type="monotone"
                                    dataKey="amount"
                                    stroke="#4F46E5"
                                    fillOpacity={1}
                                    fill="url(#colorRevenue)"
                                />
                            </AreaChart>
                        </ResponsiveContainer>
                    </div>
                </div>}

                {/* User Growth Chart */}
                <div className="bg-white rounded-xl border border-gray-100 p-6 shadow-sm">
                    <h3 className="text-lg font-bold text-gray-900 mb-6">User Growth (30 Days)</h3>
                    <div className="h-[300px] w-full">
                        <ResponsiveContainer width="100%" height="100%">
                            <BarChart data={data.userChart}>
                                <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f3f4f6" />
                                <XAxis
                                    dataKey="date"
                                    tickFormatter={(str) => new Date(str).toLocaleDateString(undefined, { month: 'short', day: 'numeric' })}
                                    stroke="#9CA3AF"
                                    fontSize={12}
                                />
                                <YAxis
                                    stroke="#9CA3AF"
                                    fontSize={12}
                                />
                                <Tooltip
                                    labelFormatter={(label) => new Date(label).toLocaleDateString()}
                                />
                                <Bar dataKey="count" fill="#10B981" radius={[4, 4, 0, 0]} />
                            </BarChart>
                        </ResponsiveContainer>
                    </div>
                </div>
            </div>
        </div>
    );
}
