import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

function jsonResponse(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

const ALLOWED_ROLES = ["admin", "manager", "worker"];

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse({ error: "Missing Authorization header" }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    // Client scoped to the caller's own JWT -- used only to find out who is
    // calling and whether they're an admin. Never used to write data.
    const callerClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const {
      data: { user: caller },
      error: callerError,
    } = await callerClient.auth.getUser();

    if (callerError || !caller) {
      return jsonResponse({ error: "Invalid session" }, 401);
    }

    const { data: callerProfile, error: profileError } = await callerClient
      .from("profiles")
      .select("role, farm_id")
      .eq("id", caller.id)
      .single();

    if (profileError || !callerProfile || callerProfile.role !== "admin") {
      return jsonResponse({ error: "Only an admin can create users" }, 403);
    }

    const body = await req.json().catch(() => ({}));
    const { full_name, email, phone, password, role } = body ?? {};

    if (!full_name || !email || !password || !role) {
      return jsonResponse(
        { error: "full_name, email, password and role are required" },
        400,
      );
    }
    if (!ALLOWED_ROLES.includes(role)) {
      return jsonResponse({ error: "Invalid role" }, 400);
    }
    if (String(password).length < 6) {
      return jsonResponse(
        { error: "Password must be at least 6 characters" },
        400,
      );
    }

    // Service-role client -- only ever used server-side, never shipped to
    // the Flutter app. Needed for the admin API and to write
    // user_credentials regardless of RLS.
    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: created, error: createError } = await adminClient.auth
      .admin.createUser({
        email,
        password,
        email_confirm: true,
        user_metadata: {
          full_name,
          phone: phone ?? null,
          role,
          farm_id: callerProfile.farm_id,
        },
      });

    if (createError || !created.user) {
      return jsonResponse(
        { error: createError?.message ?? "Could not create user" },
        400,
      );
    }

    // profiles row is created automatically by the on_auth_user_created
    // trigger from the user_metadata above. user_credentials is only known
    // here (it needs the plain password), so it's inserted explicitly.
    const { error: credentialsError } = await adminClient
      .from("user_credentials")
      .insert({
        user_id: created.user.id,
        farm_id: callerProfile.farm_id,
        password,
      });

    if (credentialsError) {
      return jsonResponse({ error: credentialsError.message }, 500);
    }

    return jsonResponse({ id: created.user.id, email: created.user.email }, 200);
  } catch (err) {
    return jsonResponse({ error: String(err) }, 500);
  }
});
