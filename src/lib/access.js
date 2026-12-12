// What the signed-in person may see. The list comes from the server with their account.
export const can = (user, area) => !!user?.areas?.includes(area);

export const isStaff = user => (user?.areas?.length ?? 0) > 0;
