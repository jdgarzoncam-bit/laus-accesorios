export async function requireAdminProfile(db, user) {
  if (!user?.id) throw new Error("login_required");
  if (!db || typeof db.from !== "function") throw new Error("auth_service_unavailable");

  const result = await db
    .from("admin_profiles")
    .select("user_id,role")
    .eq("user_id", user.id)
    .maybeSingle();

  if (result?.error) throw result.error;
  if (
    !result?.data ||
    result.data.user_id !== user.id ||
    result.data.role !== "admin"
  ) {
    throw new Error("admin_required");
  }

  return result.data;
}
