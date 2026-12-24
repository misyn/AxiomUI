-- Explicit source loader for the user's own trusted Axiom distribution.
-- No hardcoded remote server, no automatic remote execution, no anti-cheat bypasses.
return function(options)
    options=options or {}
    local source=options.Source
    if not source then
        if options.Path then
            local reader=options.Read or readfile
            assert(type(reader)=="function","No filesystem reader; paste the bundled library instead")
            source=reader(options.Path)
        elseif options.URL then
            assert(type(options.URL)=="string" and options.URL:match("^https://"),"Use a trusted HTTPS release URL")
            assert(options.TrustRemote==true,"Explicit TrustRemote=true required")
            local fetch=options.Fetch or function(url) return game:HttpGet(url) end
            source=fetch(options.URL)
        else
            error("Specify Source, Path, or URL",2)
        end
    end
    assert(type(source)=="string" and #source>0 and #source<=4*1024*1024,"Invalid library source")
    if options.Verify then assert(options.Verify(source),"Source verification failed") end
    local compile=options.Compile or loadstring
    assert(type(compile)=="function","No dynamic compiler; use the ModuleScript build in Studio")
    local chunk,err=compile(source,"@AxiomUI")
    assert(chunk,err or "Library compilation failed")
    local library=chunk()
    assert(type(library)=="table" and type(library.new)=="function" and type(library.Version)=="string","Unexpected library API")
    if options.Version then assert(library.Version==options.Version,"Unexpected library version") end
    return library
end
