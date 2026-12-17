import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface AttachmentPayload {
  name: string;
  mimeType: string;
  base64Data: string;
}

interface ChatMessagePayload {
  text: string;
  isUser: boolean;
}

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) {
      return new Response(
        JSON.stringify({
          error: "GEMINI_API_KEY belum dikonfigurasi di Supabase Secrets.",
        }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const body = await req.json();
    const model = (body.model as string) || "gemini-2.5-flash";
    const thinkingLevel = ((body.thinkingLevel as string) || "medium")
      .toLowerCase();
    const prompt = (body.prompt as string) || "";
    const history = (body.history as ChatMessagePayload[]) || [];
    const attachments = (body.attachments as AttachmentPayload[]) || [];
    const userContext = (body.userContext as Record<string, unknown>) || {};

    const systemInstruction =
      "Kamu adalah UKKMate AI Assistant untuk siswa dan guru SMK (jurusan RPL dan TKJ). " +
      "Jawablah dalam bahasa Indonesia yang jelas, terstruktur, dan akurat sesuai standar Uji Kompetensi Keahlian (UKK) BNSP. " +
      `Konteks pengguna saat ini: ${JSON.stringify(userContext)}.`;

    const contents = history.slice(-10).map((m) => ({
      role: m.isUser ? "user" : "model",
      parts: [{ text: m.text }],
    }));

    const currentParts: Array<Record<string, unknown>> = [];
    if (prompt.trim().length > 0) {
      currentParts.push({ text: prompt.trim() });
    }
    for (const att of attachments) {
      if (att.base64Data && att.mimeType) {
        currentParts.push({
          inlineData: {
            mimeType: att.mimeType,
            data: att.base64Data,
          },
        });
      }
    }
    if (currentParts.length === 0) {
      currentParts.push({ text: "Halo, bantu saya belajar UKK SMK." });
    }

    contents.push({ role: "user", parts: currentParts });

    const thinkingBudget =
      thinkingLevel === "low"
        ? 0
        : thinkingLevel === "high"
          ? 4096
          : 1024;

    const requestBodyWithThinking = JSON.stringify({
      systemInstruction: { parts: [{ text: systemInstruction }] },
      contents,
      generationConfig: {
        temperature: 0.7,
        thinkingConfig: { thinkingBudget },
      },
    });
    const requestBodyPlain = JSON.stringify({
      systemInstruction: { parts: [{ text: systemInstruction }] },
      contents,
      generationConfig: {
        temperature: 0.7,
      },
    });

    const candidateModels = Array.from(
      new Set([
        model,
        "gemini-3.5-flash-lite",
        "gemini-3-flash-preview",
        "gemini-3.5-flash",
      ]),
    );

    let geminiRes: Response | null = null;
    // deno-lint-ignore no-explicit-any
    let data: any = {};
    let usedModel = model;

    outer: for (const candidateModel of candidateModels) {
      const vertexExpressUrl =
        `https://aiplatform.googleapis.com/v1/publishers/google/models/${encodeURIComponent(candidateModel)}:generateContent?key=${encodeURIComponent(apiKey)}`;
      const aiStudioUrl =
        `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(candidateModel)}:generateContent?key=${encodeURIComponent(apiKey)}`;

      // AQ.-prefixed keys from Google AI Studio / Vertex Express use aiplatform.googleapis.com,
      // while AIza... keys use generativelanguage.googleapis.com. Try primary then fallback.
      const endpoints = apiKey.startsWith("AQ.")
        ? [vertexExpressUrl, aiStudioUrl]
        : [aiStudioUrl, vertexExpressUrl];

      for (const url of endpoints) {
        let res = await fetch(url, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: requestBodyWithThinking,
        });
        // Some lightweight models reject thinkingConfig (HTTP 400); retry without it.
        if (res.status === 400) {
          res = await fetch(url, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: requestBodyPlain,
          });
        }
        geminiRes = res;
        try {
          data = await res.json();
        } catch {
          data = {};
        }
        if (res.ok) {
          usedModel = candidateModel;
          break outer;
        }
      }
    }

    if (!geminiRes || !geminiRes.ok) {
      const errObj = data?.error as { message?: string } | undefined;
      return new Response(
        JSON.stringify({
          error:
            errObj?.message ||
            `Gagal memanggil Gemini API (${geminiRes?.status ?? 502}).`,
        }),
        {
          status: geminiRes?.status ?? 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const parts = data?.candidates?.[0]?.content?.parts || [];
    const reply = parts
      .map((p: { text?: string }) => p.text || "")
      .join("")
      .trim();

    return new Response(
      JSON.stringify({
        reply: reply || "Maaf, AI belum menghasilkan jawaban.",
        model: usedModel,
        thinkingLevel,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
