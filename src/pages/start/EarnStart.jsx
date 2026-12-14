import { Navigate } from 'react-router-dom';
import { Loader } from 'lucide-react';
import { useMe } from '../../context/MeContext';
import InfluencerOnboarding from '../Influencer/InfluencerOnboarding';

/** Creator set-up, for those who do not have a creator profile yet. */
export default function EarnStart() {
  const { me } = useMe();
  if (!me) return <Loader className="mx-auto h-8 w-8 animate-spin text-blue-600" />;
  if (me.creator) return <Navigate to="/affiliate/my-dashboard" replace />;
  return <InfluencerOnboarding />;
}
