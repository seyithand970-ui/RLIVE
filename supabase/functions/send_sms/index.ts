import { Webhook } from "https://esm.sh/standardwebhooks@1.0.0";

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

function normalizeTrPhone(value: string): string {
  const digits = value.replace(/\D/g, "");
  if (digits.startsWith("0090") && digits.length === 14) return `+${digits.slice(2)}`;
  if (digits.startsWith("90") && digits.length === 12) return `+${digits}`;
  if (digits.startsWith("0") && digits.length === 11) return `+90${digits.slice(1)}`;
  if (digits.length === 10 && digits.startsWith("5")) return `+90${digits}`;
  throw new Error("Telefon numarası Türkiye cep telefonu biçiminde olmalı.");
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const hookSecret = Deno.env.get("SEND_SMS_HOOK_SECRET")?.replace(/^v1,whsec_/, "");
  const username = Deno.env.get("NETGSM_USERNAME");
  const password = Deno.env.get("NETGSM_PASSWORD");
  const sender = Deno.env.get("NETGSM_SENDER");

  if (!hookSecret || !username || !password || !sender) {
    console.error("SMS hook environment is incomplete");
    return json({ error: "SMS provider is not configured" }, 500);
  }

  try {
    const payload = await req.text();
    const webhook = new Webhook(hookSecret);
    const event = webhook.verify(payload, Object.fromEntries(req.headers)) as {
      user?: { phone?: string };
      sms?: { otp?: string };
    };

    const phone = event.user?.phone;
    const otp = event.sms?.otp;
    if (!phone || !otp) return json({ error: "Phone or OTP missing" }, 400);

    const recipient = normalizeTrPhone(phone);

    const tokenResponse = await fetch("https://ext-api.netgsm.com.tr/auth/v3/token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ username, password, scope: "sms" }),
    });
    const tokenData = await tokenResponse.json();
    if (!tokenResponse.ok || !tokenData.access_token) {
      console.error("Netgsm token request failed", tokenResponse.status, tokenData.code ?? tokenData.title);
      return json({ error: "SMS provider authentication failed" }, 502);
    }

    const smsResponse = await fetch("https://ext-api.netgsm.com.tr/sms/v3/send/otp", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${tokenData.access_token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        sender,
        recipient,
        text: `RLIVE dogrulama kodunuz: ${otp}`,
        appName: "RLIVE",
      }),
    });

    const smsData = await smsResponse.json().catch(() => ({}));
    if (smsResponse.status !== 202) {
      console.error("Netgsm OTP send failed", smsResponse.status, smsData.code ?? smsData.message);
      return json({ error: "SMS could not be sent" }, 502);
    }

    return json({});
  } catch (error) {
    console.error("Send SMS hook error", error instanceof Error ? error.message : "unknown");
    return json({ error: "Invalid hook request or SMS delivery failure" }, 400);
  }
});
